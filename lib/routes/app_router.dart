import 'package:flutter/material.dart';
import '../presentation/pages/auth/splash_page.dart';
import '../presentation/pages/auth/login_page.dart';
import '../presentation/widgets/main_navigation.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(
          builder: (_) => const SplashPage(),
          settings: settings,
        );

      case '/login':
        return MaterialPageRoute(
          builder: (_) => const LoginPage(),
          settings: settings,
        );

      case '/home':
      // Extraer el índice si se pasa como argumento
        final args = settings.arguments as Map<String, dynamic>?;
        final initialIndex = args?['initialIndex'] as int? ?? 0;

        return MaterialPageRoute(
          builder: (_) => MainNavigation(initialIndex: initialIndex),
          settings: settings,
        );

    // Nueva ruta directa para abrir la pestaña de Chat
      case '/chat':
        return MaterialPageRoute(
          builder: (_) => const MainNavigation(
            initialIndex: MainNavigation.chatTabIndex,
          ),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Página no encontrada'),
            ),
          ),
        );
    }
  }
}