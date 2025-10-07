import 'package:dio/dio.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../core/constants/api_constants.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _apiService;
  User? _currentUser;
  String? _token;

  AuthService(this._apiService);

  // Вход в систему через FastAPI
  Future<User?> login(String email, String password) async {
    try {
      final response = await _apiService.post(
        ApiConstants.login,
        data: {
          'email': email,
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        _token = data['token'];

        final userData = data['user'];
        _currentUser = User(
          id: userData['id'],
          username: userData['email'],
          fullName: userData['name'],
          role: userData['role'] == 'admin' ? UserRole.admin : UserRole.courier,
        );

        return _currentUser;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Неверный email или пароль');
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