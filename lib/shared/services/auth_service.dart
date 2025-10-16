import 'package:dio/dio.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../core/constants/api_constants.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _apiService;
  User? _currentUser;
  String? _token;

  AuthService(this._apiService);

  // Вход в систему через Django
  Future<User?> login(String username, String password) async {
    try {
      final response = await _apiService.post(
        ApiConstants.login,
        data: {
          'username': username,
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;

        _currentUser = User(
          id: data['id'].toString(),
          username: data['username'],
          fullName: '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim(),
          role: data['role'] == 'admin' ? UserRole.admin : UserRole.courier,
        );

        return _currentUser;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Неверный логин или пароль');
      }
      throw Exception('Ошибка подключения к серверу');
    } catch (e) {
      throw Exception('Ошибка входа: $e');
    }

    return null;
  }

  // Выход из системы
  Future<void> logout() async {
    try {
      await _apiService.post(ApiConstants.logout);
    } catch (e) {
      // Игнорируем ошибки при выходе
    } finally {
      _currentUser = null;
      _token = null;
    }
  }

  // Получить текущего пользователя
  Future<User?> getCurrentUser() async {
    return _currentUser;
  }

  // Проверить, авторизован ли пользователь
  Future<bool> isAuthenticated() async {
    return _currentUser != null && _token != null;
  }

  // Получить токен
  String? get token => _token;
}