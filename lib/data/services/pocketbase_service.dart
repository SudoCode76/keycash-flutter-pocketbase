import 'package:pocketbase/pocketbase.dart';
import '../../core/constants/app_constants.dart';

class PocketBaseService {
  static final PocketBaseService _instance = PocketBaseService._internal();
  factory PocketBaseService() => _instance;
  PocketBaseService._internal();

  late PocketBase _pb;
  PocketBase get pb => _pb;

  void initialize() {
    _pb = PocketBase(AppConstants.pocketbaseUrl);
  }

  // Verificar si el usuario está autenticado
  bool get isAuthenticated => _pb.authStore.isValid;

  // Obtener usuario actual
  RecordModel? get currentUser => _pb.authStore.model;

  // Registro de usuario
  Future<RecordModel?> signUp({
    required String email,
    required String password,
    required String passwordConfirm,
    required String name,
  }) async {
    try {
      final body = <String, dynamic>{
        "email": email,
        "emailVisibility": true,
        "password": password,
        "passwordConfirm": passwordConfirm,
        "name": name,
        "moneda": "BOB", // Moneda por defecto
      };

      final record = await _pb.collection('users').create(body: body);

      // Autenticar automáticamente después del registro
      await _pb.collection('users').authWithPassword(email, password);

      return record;
    } catch (e) {
      throw Exception('Error al registrar usuario: ${e.toString()}');
    }
  }

  // Iniciar sesión
  Future<RecordModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final authData = await _pb.collection('users').authWithPassword(email, password);
      return authData.record;
    } catch (e) {
      throw Exception('Error al iniciar sesión: ${e.toString()}');
    }
  }

  // Cerrar sesión
  void signOut() {
    _pb.authStore.clear();
  }

  // CRUD Categorías - CORREGIDO
  Future<List<RecordModel>> getCategorias() async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      // Usar los nombres de campo correctos según la API
      final records = await _pb.collection('categorias').getFullList(
        filter: 'user_id = "${_pb.authStore.model?.id}" && activo = true',
        sort: 'nombre',
      );
      return records;
    } catch (e) {
      print('Error al obtener categorías: $e');
      throw Exception('Error al obtener categorías: ${e.toString()}');
    }
  }

  Future<RecordModel> createCategoria({
    required String nombre,
    required String tipo, // "ingreso" o "gasto"
    required String color,
    required String icono,
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      // Usar los nombres de campo correctos
      final body = <String, dynamic>{
        "nombre": nombre,
        "tipo": tipo,
        "color": color,
        "icono": icono,
        "user_id": _pb.authStore.model?.id, // Cambiado de "usuario" a "user_id"
        "activo": true, // Cambiado de "activa" a "activo"
      };

      final record = await _pb.collection('categorias').create(body: body);
      return record;
    } catch (e) {
      print('Error al crear categoría: $e');
      throw Exception('Error al crear categoría: ${e.toString()}');
    }
  }

  // CRUD Transacciones - CORREGIDO
  Future<List<RecordModel>> getTransacciones({
    String? mes, // Formato: "2025-01"
    String? tipo, // "ingreso" o "gasto"
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      // Usar el nombre de campo correcto
      String filter = 'usuario_id = "${_pb.authStore.model?.id}"';

      if (mes != null) {
        filter += ' && fecha >= "$mes-01" && fecha <= "$mes-31"';
      }

      if (tipo != null) {
        filter += ' && tipo = "$tipo"';
      }

      final records = await _pb.collection('transacciones').getFullList(
        filter: filter,
        sort: '-fecha',
        expand: 'categoria_id', // Cambiado de 'categoria' a 'categoria_id'
      );
      return records;
    } catch (e) {
      print('Error al obtener transacciones: $e');
      throw Exception('Error al obtener transacciones: ${e.toString()}');
    }
  }

  Future<RecordModel> createTransaccion({
    required double monto,
    required String descripcion,
    required DateTime fecha,
    required String tipo, // "ingreso" o "gasto"
    required String categoriaId,
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      // Usar los nombres de campo correctos
      final body = <String, dynamic>{
        "monto": monto,
        "descripcion": descripcion,
        "fecha": fecha.toIso8601String().split('T')[0], // Solo fecha YYYY-MM-DD
        "tipo": tipo,
        "categoria_id": categoriaId, // Cambiado de "categoria" a "categoria_id"
        "usuario_id": _pb.authStore.model?.id, // Cambiado de "usuario" a "usuario_id"
      };

      final record = await _pb.collection('transacciones').create(body: body);
      return record;
    } catch (e) {
      print('Error al crear transacción: $e');
      throw Exception('Error al crear transacción: ${e.toString()}');
    }
  }

  Future<RecordModel> updateTransaccion({
    required String id,
    required double monto,
    required String descripcion,
    required DateTime fecha,
    required String tipo,
    required String categoriaId,
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      final body = <String, dynamic>{
        "monto": monto,
        "descripcion": descripcion,
        "fecha": fecha.toIso8601String().split('T')[0],
        "tipo": tipo,
        "categoria_id": categoriaId, // Cambiado
      };

      final record = await _pb.collection('transacciones').update(id, body: body);
      return record;
    } catch (e) {
      throw Exception('Error al actualizar transacción: ${e.toString()}');
    }
  }

  Future<void> deleteTransaccion(String id) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      await _pb.collection('transacciones').delete(id);
    } catch (e) {
      throw Exception('Error al eliminar transacción: ${e.toString()}');
    }
  }

  // Obtener resumen mensual
  Future<Map<String, dynamic>> getResumenMensual(String mes) async {
    try {
      final transacciones = await getTransacciones(mes: mes);

      double totalIngresos = 0;
      double totalGastos = 0;

      for (final transaccion in transacciones) {
        final monto = transaccion.data['monto'] as num;
        final tipo = transaccion.data['tipo'] as String;

        if (tipo == 'ingreso') {
          totalIngresos += monto.toDouble();
        } else {
          totalGastos += monto.toDouble();
        }
      }

      return {
        'totalIngresos': totalIngresos,
        'totalGastos': totalGastos,
        'balance': totalIngresos - totalGastos,
        'transacciones': transacciones,
      };
    } catch (e) {
      throw Exception('Error al obtener resumen mensual: ${e.toString()}');
    }
  }
}