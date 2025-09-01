import 'package:flutter/foundation.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../data/services/pocketbase_service.dart';

class AuthProvider with ChangeNotifier {
  final PocketBaseService _pocketBaseService = PocketBaseService();

  bool _isLoading = false;
  String? _error;
  RecordModel? _currentUser;

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  RecordModel? get currentUser => _currentUser;
  bool get isAuthenticated => _pocketBaseService.isAuthenticated;

  // Constructor
  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    // Si hay auth persistido, intenta refrescar para extender la validez
    await tryRefreshAuth();
  }

  // Intentar refrescar el token (si existe)
  Future<void> tryRefreshAuth() async {
    try {
      if (_pocketBaseService.isAuthenticated) {
        await _pocketBaseService.pb.collection('users').authRefresh();
        _currentUser = _pocketBaseService.currentUser;
      }
    } catch (e) {
      // Si falla el refresh (token expirado/invalidado), limpiar sesión
      _pocketBaseService.signOut();
      _currentUser = null;
      if (kDebugMode) {
        print('authRefresh falló: $e');
      }
    } finally {
      notifyListeners();
    }
  }

  // Limpiar error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Registro
  Future<bool> signUp({
    required String email,
    required String password,
    required String passwordConfirm,
    required String name,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Validaciones básicas
      if (password != passwordConfirm) {
        throw Exception('Las contraseñas no coinciden');
      }

      if (password.length < 6) {
        throw Exception('La contraseña debe tener al menos 6 caracteres');
      }

      if (!email.contains('@')) {
        throw Exception('Por favor ingresa un email válido');
      }

      if (name.trim().isEmpty) {
        throw Exception('Por favor ingresa tu nombre');
      }

      final user = await _pocketBaseService.signUp(
        email: email.trim(),
        password: password,
        passwordConfirm: passwordConfirm,
        name: name.trim(),
      );

      if (user != null) {
        _currentUser = user;
        // Esperar un poco antes de crear categorías para asegurar que el token esté activo
        await Future.delayed(const Duration(milliseconds: 500));
        await _createDefaultCategories();
        _setLoading(false);
        return true;
      }

      throw Exception('Error desconocido al registrar usuario');
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      _setLoading(false);
      return false;
    }
  }

  // Iniciar sesión
  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      if (email.trim().isEmpty || password.isEmpty) {
        throw Exception('Por favor completa todos los campos');
      }

      final user = await _pocketBaseService.signIn(
        email: email.trim(),
        password: password,
      );

      if (user != null) {
        _currentUser = user;
        _setLoading(false);
        return true;
      }

      throw Exception('Error desconocido al iniciar sesión');
    } catch (e) {
      String errorMessage = e.toString().replaceAll('Exception: ', '');

      // Personalizar mensajes de error comunes
      if (errorMessage.contains('Failed to authenticate')) {
        errorMessage = 'Email o contraseña incorrectos';
      } else if (errorMessage.contains('network')) {
        errorMessage = 'Error de conexión. Verifica tu internet';
      }

      _setError(errorMessage);
      _setLoading(false);
      return false;
    }
  }

  // Cerrar sesión
  void signOut() {
    _pocketBaseService.signOut();
    _currentUser = null;
    _clearError();
    notifyListeners();
  }

  // Crear categorías por defecto al registrarse - MEJORADO
  Future<void> _createDefaultCategories() async {
    try {
      print('Creando categorías por defecto...');

      // Categorías de gastos por defecto
      final categoriasGastos = [
        {'nombre': 'Alimentación', 'color': '#FF5722', 'icono': 'restaurant'},
        {'nombre': 'Transporte', 'color': '#2196F3', 'icono': 'directions_car'},
        {'nombre': 'Entretenimiento', 'color': '#9C27B0', 'icono': 'movie'},
        {'nombre': 'Servicios', 'color': '#FF9800', 'icono': 'receipt'},
        {'nombre': 'Salud', 'color': '#F44336', 'icono': 'local_hospital'},
      ];

      // Categorías de ingresos por defecto
      final categoriasIngresos = [
        {'nombre': 'Salario', 'color': '#4CAF50', 'icono': 'work'},
        {'nombre': 'Freelance', 'color': '#00BCD4', 'icono': 'computer'},
        {'nombre': 'Inversiones', 'color': '#795548', 'icono': 'trending_up'},
      ];

      // Crear categorías de gastos
      for (final categoria in categoriasGastos) {
        try {
          await _pocketBaseService.createCategoria(
            nombre: categoria['nombre']!,
            tipo: 'gasto',
            color: categoria['color']!,
            icono: categoria['icono']!,
          );
          print('Categoría creada: ${categoria['nombre']}');
        } catch (e) {
          print('Error al crear categoría ${categoria['nombre']}: $e');
        }
      }

      // Crear categorías de ingresos
      for (final categoria in categoriasIngresos) {
        try {
          await _pocketBaseService.createCategoria(
            nombre: categoria['nombre']!,
            tipo: 'ingreso',
            color: categoria['color']!,
            icono: categoria['icono']!,
          );
          print('Categoría creada: ${categoria['nombre']}');
        } catch (e) {
          print('Error al crear categoría ${categoria['nombre']}: $e');
        }
      }

      print('Categorías por defecto creadas exitosamente');
    } catch (e) {
      // No mostrar error si falla la creación de categorías por defecto
      print('Error general al crear categorías por defecto: $e');
    }
  }

  // Métodos auxiliares privados
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}