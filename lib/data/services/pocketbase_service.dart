import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';

class PocketBaseService {
  static final PocketBaseService _instance = PocketBaseService._internal();
  factory PocketBaseService() => _instance;
  PocketBaseService._internal();

  late PocketBase _pb;
  PocketBase get pb => _pb;

  // Inicialización asíncrona con persistencia del AuthStore
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final initial = prefs.getString('pb_auth');

    _pb = PocketBase(
      AppConstants.pocketbaseUrl,
      authStore: AsyncAuthStore(
        // Guarda el estado de auth cada vez que cambia
        save: (String data) async {
          await prefs.setString('pb_auth', data);
        },
        // Carga inicial (si existe)
        initial: initial,
      ),
    );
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

      print('=== DEBUG CATEGORÍAS ===');
      print('Usuario actual ID: ${_pb.authStore.model?.id}');
      print('Usuario actual data: ${_pb.authStore.model?.data}');

      // Cambiar el filtro para usar el ID correcto del usuario autenticado
      final userId = _pb.authStore.model?.id;
      final filter = 'user_id = "$userId" && activo = true';

      print('Filtro aplicado: $filter');

      final records = await _pb.collection('categorias').getFullList(
        filter: filter,
        sort: 'tipo,nombre',
      );

      print('Categorías encontradas: ${records.length}');
      for (var record in records) {
        print('- ${record.data['nombre']} (${record.data['tipo']}) - user_id: ${record.data['user_id']}');
      }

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

      final body = <String, dynamic>{
        "nombre": nombre,
        "tipo": tipo,
        "color": color,
        "icono": icono,
        "user_id": _pb.authStore.model?.id,
        "activo": true,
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
    String? fecha, // Formato: "2025-01-15"
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      String filter = 'usuario_id = "${_pb.authStore.model?.id}"';

      if (fecha != null) {
        // Filtro por fecha específica
        filter += ' && fecha = "$fecha"';
      } else if (mes != null) {
        // Filtro por mes
        filter += ' && fecha >= "$mes-01" && fecha <= "$mes-31"';
      }

      if (tipo != null) {
        filter += ' && tipo = "$tipo"';
      }

      final records = await _pb.collection('transacciones').getFullList(
        filter: filter,
        sort: '-fecha,-created',
        expand: 'categoria_id',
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

      // FORMATO CORREGIDO - Crear fecha al inicio del día seleccionado
      final fechaCorregida = DateTime(fecha.year, fecha.month, fecha.day);
      final fechaFormatted = fechaCorregida.toUtc().toIso8601String();

      final body = <String, dynamic>{
        "monto": monto,
        "descripcion": descripcion,
        "fecha": fechaFormatted, // Ahora envía fecha completa con hora
        "tipo": tipo,
        "categoria_id": categoriaId,
        "usuario_id": _pb.authStore.model?.id,
      };

      print('\n📤 === ENVIANDO TRANSACCIÓN A POCKETBASE ===');
      print('URL: ${AppConstants.pocketbaseUrl}/api/collections/transacciones/records');
      print('Fecha original seleccionada: $fecha');
      print('Fecha corregida (inicio del día): $fechaCorregida');
      print('Fecha formateada para BD: $fechaFormatted');
      print('Body completo: $body');

      final record = await _pb.collection('transacciones').create(body: body);

      print('✅ Respuesta exitosa de PocketBase:');
      print('   ID creado: ${record.id}');
      print('   Fecha guardada en BD: ${record.data['fecha']}');
      print('   Monto: ${record.data['monto']}');
      print('   Tipo: ${record.data['tipo']}');
      print('   Descripción: ${record.data['descripcion']}');
      print('================================================\n');

      return record;
    } catch (e) {
      print('❌ Error detallado al crear transacción:');
      print('   Error: $e');
      print('   Tipo de error: ${e.runtimeType}');
      if (e.toString().contains('validation')) {
        print('   ⚠️ Error de validación - revisar campos requeridos');
      }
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

      final fechaCorregida = DateTime(fecha.year, fecha.month, fecha.day);
      final fechaFormatted = fechaCorregida.toUtc().toIso8601String();

      final body = <String, dynamic>{
        "monto": monto,
        "descripcion": descripcion,
        "fecha": fechaFormatted,
        "tipo": tipo,
        "categoria_id": categoriaId,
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

  // Obtener transacciones de una fecha específica
  Future<List<RecordModel>> getTransaccionesByDate(DateTime fecha) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      final fechaFormatted = fecha.toIso8601String().split('T')[0];

      final records = await getTransacciones(fecha: fechaFormatted);

      return records;
    } catch (e) {
      print('Error al obtener transacciones por fecha: $e');
      throw Exception('Error al obtener transacciones por fecha: ${e.toString()}');
    }
  }

  // Obtener estadísticas generales
  Future<Map<String, dynamic>> getEstadisticasGenerales() async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      final todasTransacciones = await _pb.collection('transacciones').getFullList(
        filter: 'usuario_id = "${_pb.authStore.model?.id}"',
        expand: 'categoria_id',
      );

      double totalIngresos = 0;
      double totalGastos = 0;
      int cantidadTransacciones = todasTransacciones.length;

      for (final transaccion in todasTransacciones) {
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
        'cantidadTransacciones': cantidadTransacciones,
        'promedioGastos': cantidadTransacciones > 0 ? totalGastos / cantidadTransacciones : 0,
        'promedioIngresos': cantidadTransacciones > 0 ? totalIngresos / cantidadTransacciones : 0,
      };
    } catch (e) {
      throw Exception('Error al obtener estadísticas: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>> getResumenMensualCorregido(int year, int month) async {
    try {
      if (!isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      final userId = _pb.authStore.model?.id;

      print('\n=== DEBUG RESUMEN MENSUAL CORREGIDO ===');
      print('Usuario ID: $userId');
      print('Año: $year, Mes: $month');

      // MÉTODO 1: Obtener todas las transacciones del usuario
      final filterBasico = 'usuario_id = "$userId"';
      print('Filtro básico: $filterBasico');

      final todasTransacciones = await _pb.collection('transacciones').getFullList(
        filter: filterBasico,
        sort: '-created',
        expand: 'categoria_id',
      );

      print('Total transacciones usuario: ${todasTransacciones.length}');

      // MÉTODO 2: Filtrar localmente por año y mes
      final transaccionesMes = todasTransacciones.where((transaccion) {
        final fechaBD = transaccion.data['fecha'] as String;
        try {
          final fechaParsed = DateTime.parse(fechaBD);
          final coincideAno = fechaParsed.year == year;
          final coincideMes = fechaParsed.month == month;

          print('Fecha BD: $fechaBD -> Año: ${fechaParsed.year}, Mes: ${fechaParsed.month} | Coincide: ${coincideAno && coincideMes}');

          return coincideAno && coincideMes;
        } catch (e) {
          print('Error parseando fecha: $fechaBD -> $e');
          return false;
        }
      }).toList();

      print('Transacciones del mes $month/$year: ${transaccionesMes.length}');

      // Calcular totales
      double totalIngresos = 0;
      double totalGastos = 0;

      for (final transaccion in transaccionesMes) {
        final monto = (transaccion.data['monto'] as num).toDouble();
        final tipo = transaccion.data['tipo'] as String;
        final descripcion = transaccion.data['descripcion'] as String;

        print('- $descripcion: Bs. $monto ($tipo)');

        if (tipo == 'ingreso') {
          totalIngresos += monto;
        } else if (tipo == 'gasto') {
          totalGastos += monto;
        }
      }

      final balance = totalIngresos - totalGastos;

      print('\n📊 RESULTADOS:');
      print('Total ingresos: Bs. $totalIngresos');
      print('Total gastos: Bs. $totalGastos');
      print('Balance: Bs. $balance');
      print('================================\n');

      return {
        'totalIngresos': totalIngresos,
        'totalGastos': totalGastos,
        'balance': balance,
        'transacciones': transaccionesMes,
        'cantidadTransacciones': transaccionesMes.length,
      };
    } catch (e) {
      print('❌ Error en getResumenMensualCorregido: $e');
      throw Exception('Error al obtener resumen mensual: ${e.toString()}');
    }
  }
}