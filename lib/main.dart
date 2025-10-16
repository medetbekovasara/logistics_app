import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/courier/presentation/providers/order_provider.dart';
import 'features/courier/presentation/providers/courier_status_provider.dart';
import 'features/courier/presentation/providers/pickup_provider.dart';
import 'features/courier/domain/repositories/routing_repo.dart';
import 'features/courier/data/repositories/backend_routing_repo.dart';
import 'features/courier/presentation/pages/home_page.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/domain/entities/user.dart';
import 'shared/services/api_service.dart';
import 'shared/services/location_service.dart';
import 'shared/services/storage_service.dart';
import 'shared/services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core/theme/app_theme.dart';
import 'features/courier/domain/repositories/shift_repo.dart';
import 'features/courier/data/repositories/in_memory_shift_repo.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<_MyAppState>()?.restartApp();
  }

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Key _appKey = UniqueKey();

  void restartApp() {
    setState(() {
      _appKey = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _appKey,
      child: MultiProvider(
        providers: [
          // Services
          Provider<ApiService>(
            create: (_) => ApiService(),
          ),
          Provider<LocationService>(
            create: (_) => LocationService(),
          ),
          Provider<StorageService>(
            create: (_) => StorageService(),
          ),
          Provider<AuthService>(
            create: (context) => AuthService(context.read<ApiService>()),
          ),
          Provider<ShiftRepo>(
            create: (_) => InMemoryShiftRepo(),
            dispose: (_, repo) {
              if (repo is InMemoryShiftRepo) {
                repo.dispose();
              }
            },
          ),
          Provider<RoutingRepo>(
            create: (context) => BackendRoutingRepo(
              context.read<ApiService>(),
            ),
          ),
          // Providers
          ChangeNotifierProvider<AuthProvider>(
            create: (context) => AuthProvider(
              context.read<AuthService>(),
            )..init(),
          ),
          ChangeNotifierProvider<CourierStatusProvider>(
            create: (context) => CourierStatusProvider(
              context.read<ApiService>(),
              context.read<LocationService>(),
              context.read<ShiftRepo>(),
            ),
          ),
          ChangeNotifierProvider<OrderProvider>(
            create: (context) => OrderProvider(
              apiService: context.read<ApiService>(),
              locationService: context.read<LocationService>(),
              storageService: context.read<StorageService>(),
            ),
          ),
          ChangeNotifierProvider<PickupProvider>(
            create: (context) => PickupProvider(
              context.read<ApiService>(),
            ),
          ),
        ],
        child: MaterialApp(
          title: 'Logistics Courier',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: const AuthWrapper(),
        ),
      ),
    );
  }
}

// Обертка для проверки авторизации
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<AuthProvider, ({bool isLoading, bool isAuthenticated, User? user})>(
      selector: (context, authProvider) => (
        isLoading: authProvider.isLoading,
        isAuthenticated: authProvider.isAuthenticated,
        user: authProvider.currentUser,
      ),
      builder: (context, authState, child) {
        if (authState.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (authState.isAuthenticated && authState.user != null) {
          final user = authState.user!;

          if (user.role == UserRole.admin) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.admin_panel_settings, size: 80, color: Colors.blue),
                    const SizedBox(height: 20),
                    const Text(
                      'Веб-админка',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    const Text('Откройте веб-админку в браузере:'),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final uri = Uri.parse('http://localhost:8000/admin');
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri);
                        }
                      },
                      icon: const Icon(Icons.open_in_browser),
                      label: const Text('Открыть http://localhost:8000/admin'),
                    ),
                    const SizedBox(height: 40),
                    TextButton(
                      onPressed: () => context.read<AuthProvider>().logout(),
                      child: const Text('Выйти'),
                    ),
                  ],
                ),
              ),
            );
          } else {
            return const HomePage();
          }
        }

        return const LoginPage();
      },
    );
  }
}
