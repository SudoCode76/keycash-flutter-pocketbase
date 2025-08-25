import 'package:flutter/foundation.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../data/services/pocketbase_service.dart';

class TransactionProvider with ChangeNotifier {
  final PocketBaseService _pocketBaseService = PocketBaseService();

  bool _isLoading = false;
  String? _error;
  List<RecordModel> _transacciones = [];
  List<RecordModel> _categorias = [];
  double _ingresosHoy = 0.0;
  double _gastosHoy = 0.0;

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<RecordModel> get transacciones => _transacciones;
  List<RecordModel> get categorias => _categorias;
  double get ingresosHoy => _ingresosHoy;
  double get gastosHoy => _gastosHoy;
  double get balanceHoy => _ingresosHoy - _gastosHoy;

  // Obtener transacciones de hoy - MÉTODO PRINCIPAL (filtro local)
  Future<void> loadTodayTransactions() async {
    _setLoading(true);
    _clearError();

    try {
      final today = DateTime.now();
      final todayString = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      print('=== DEBUG TRANSACCIONES DE HOY ===');
      print('Fecha actual: $today');
      print('Fecha buscada: $todayString');
      print('Usuario ID: ${_pocketBaseService.currentUser?.id}');

      if (!_pocketBaseService.isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      final userId = _pocketBaseService.currentUser?.id;

      // Obtener TODAS las transacciones del usuario
      final filter = 'usuario_id = "$userId"';
      print('Filtro aplicado: $filter');

      final allRecords = await _pocketBaseService.pb.collection('transacciones').getFullList(
        filter: filter,
        sort: '-created',
        expand: 'categoria_id',
      );

      print('Total transacciones del usuario: ${allRecords.length}');

      // Filtrar localmente por fecha
      final todayTransactions = allRecords.where((record) {
        final fechaBD = record.data['fecha'] as String;
        // Extraer solo la parte de fecha (YYYY-MM-DD) de la fecha de BD
        final fechaBDSoloFecha = fechaBD.split('T')[0].split(' ')[0];

        print('Comparando fecha: $fechaBDSoloFecha == $todayString');
        return fechaBDSoloFecha == todayString;
      }).toList();

      print('Transacciones de hoy encontradas: ${todayTransactions.length}');

      for (var i = 0; i < todayTransactions.length; i++) {
        final trans = todayTransactions[i];
        print('[$i] ${trans.data['descripcion']}: ${trans.data['monto']} (${trans.data['tipo']})');
      }

      _transacciones = todayTransactions;
      _calcularTotalesHoy();
      _setLoading(false);
    } catch (e) {
      print('❌ ERROR al cargar transacciones: $e');
      _setError('Error al cargar transacciones: ${e.toString()}');
      _setLoading(false);
    }
  }

  // Método alternativo con rango de fechas
  Future<void> loadTodayTransactionsWithRange() async {
    _setLoading(true);
    _clearError();

    try {
      final today = DateTime.now();
      // Crear fecha de inicio y fin del día
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);

      // Formatear para PocketBase (ISO string)
      final startOfDayFormatted = startOfDay.toUtc().toIso8601String();
      final endOfDayFormatted = endOfDay.toUtc().toIso8601String();

      print('=== DEBUG MÉTODO RANGO DE FECHAS ===');
      print('Inicio del día (UTC): $startOfDayFormatted');
      print('Fin del día (UTC): $endOfDayFormatted');

      if (!_pocketBaseService.isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      final userId = _pocketBaseService.currentUser?.id;

      // FILTRO con rango de fechas
      final filter = 'usuario_id = "$userId" && fecha >= "$startOfDayFormatted" && fecha <= "$endOfDayFormatted"';
      print('Filtro aplicado: $filter');

      final records = await _pocketBaseService.pb.collection('transacciones').getFullList(
        filter: filter,
        sort: '-created',
        expand: 'categoria_id',
      );

      print('Transacciones encontradas con rango: ${records.length}');

      _transacciones = records;
      _calcularTotalesHoy();
      _setLoading(false);
    } catch (e) {
      print('❌ ERROR en método con rango: $e');
      _setError('Error al cargar transacciones: ${e.toString()}');
      _setLoading(false);
    }
  }

  // Calcular totales del día
  void _calcularTotalesHoy() {
    double ingresos = 0.0;
    double gastos = 0.0;

    print('\n=== CALCULANDO TOTALES ===');
    print('Transacciones a procesar: ${_transacciones.length}');

    for (var i = 0; i < _transacciones.length; i++) {
      final transaccion = _transacciones[i];
      final monto = (transaccion.data['monto'] as num).toDouble();
      final tipo = transaccion.data['tipo'] as String;

      print('[$i] ${transaccion.data['descripcion']}: Bs. $monto ($tipo)');

      if (tipo == 'ingreso') {
        ingresos += monto;
      } else if (tipo == 'gasto') {
        gastos += monto;
      } else {
        print('    ⚠️ Tipo desconocido: $tipo');
      }
    }

    _ingresosHoy = ingresos;
    _gastosHoy = gastos;

    print('\n=== TOTALES FINALES ===');
    print('💰 Ingresos hoy: Bs. $_ingresosHoy');
    print('💸 Gastos hoy: Bs. $_gastosHoy');
    print('📊 Balance: Bs. ${_ingresosHoy - _gastosHoy}');
    print('========================\n');
  }

  // Obtener categorías
  Future<void> loadCategorias() async {
    try {
      print('🏷️ Cargando categorías...');
      final records = await _pocketBaseService.getCategorias();
      print('✅ Categorías cargadas: ${records.length}');
      _categorias = records;
      notifyListeners();
    } catch (e) {
      print('❌ Error al cargar categorías: $e');
      _setError('Error al cargar categorías: ${e.toString()}');
    }
  }

  // Crear nueva transacción
  Future<bool> createTransaccion({
    required double monto,
    required String descripcion,
    required String tipo,
    required String categoriaId,
    DateTime? fecha,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final fechaFinal = fecha ?? DateTime.now();

      print('\n=== CREANDO TRANSACCIÓN ===');
      print('💰 Monto: Bs. $monto');
      print('📝 Descripción: $descripcion');
      print('🏷️ Tipo: $tipo');
      print('📂 Categoría ID: $categoriaId');
      print('📅 Fecha: $fechaFinal');

      await _pocketBaseService.createTransaccion(
        monto: monto,
        descripcion: descripcion,
        fecha: fechaFinal,
        tipo: tipo,
        categoriaId: categoriaId,
      );

      print('✅ Transacción creada exitosamente');
      print('🔄 Recargando datos...');

      // Recargar transacciones después de crear una nueva
      await loadTodayTransactions();
      return true;
    } catch (e) {
      print('❌ Error al crear transacción: $e');
      _setError('Error al crear transacción: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }

  // Método para probar ambas estrategias
  Future<void> testBothMethods() async {
    print('\n🔬 === PROBANDO AMBOS MÉTODOS ===');

    print('\n1️⃣ Método con filtro local:');
    await loadTodayTransactions();
    final result1Count = _transacciones.length;
    final result1Ingresos = _ingresosHoy;
    final result1Gastos = _gastosHoy;
    print('Resultado método 1: $result1Count transacciones');

    print('\n2️⃣ Método con rango de fechas:');
    await loadTodayTransactionsWithRange();
    final result2Count = _transacciones.length;
    final result2Ingresos = _ingresosHoy;
    final result2Gastos = _gastosHoy;
    print('Resultado método 2: $result2Count transacciones');

    print('\n📊 COMPARACIÓN FINAL:');
    print('Método 1 (filtro local): $result1Count transacciones (I: Bs. $result1Ingresos, G: Bs. $result1Gastos)');
    print('Método 2 (rango fechas): $result2Count transacciones (I: Bs. $result2Ingresos, G: Bs. $result2Gastos)');

    // Usar el método que devuelva más resultados
    if (result1Count >= result2Count) {
      print('✅ Usando método 1 (filtro local) como definitivo');
      await loadTodayTransactions();
    } else {
      print('✅ Usando método 2 (rango fechas) como definitivo');
      await loadTodayTransactionsWithRange();
    }
  }

  // Debug completo de información
  Future<void> debugCompleteInfo() async {
    print('\n🔍 === DEBUG COMPLETO ===');

    try {
      // Info del usuario
      print('👤 Usuario autenticado: ${_pocketBaseService.isAuthenticated}');
      print('👤 Usuario actual ID: ${_pocketBaseService.currentUser?.id}');
      print('👤 Usuario nombre: ${_pocketBaseService.currentUser?.data['name']}');

      // Info de categorías
      print('\n🏷️ Categorías disponibles (${_categorias.length}):');
      for (var cat in _categorias) {
        print('   - ${cat.data['nombre']} (${cat.data['tipo']}) - ID: ${cat.id}');
      }

      // Info de transacciones
      print('\n💳 Transacciones de hoy (${_transacciones.length}):');
      for (var trans in _transacciones) {
        final categoria = trans.expand['categoria_id']?.isNotEmpty == true
            ? trans.expand['categoria_id']?.first
            : null;
        final categoriaNombre = categoria?.data['nombre'] ?? 'Sin categoría';
        print('   - ${trans.data['descripcion']}: Bs. ${trans.data['monto']} (${trans.data['tipo']}) - $categoriaNombre');
      }

      // Totales
      print('\n📊 RESUMEN FINANCIERO:');
      print('   💰 Ingresos del día: Bs. $_ingresosHoy');
      print('   💸 Gastos del día: Bs. $_gastosHoy');
      print('   📈 Balance del día: Bs. ${balanceHoy}');

      // Fecha actual
      final today = DateTime.now();
      print('\n📅 INFORMACIÓN DE FECHA:');
      print('   🕐 Hora actual: $today');
      print('   📆 Fecha buscada: ${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}');

    } catch (e) {
      print('❌ Error en debug completo: $e');
    }

    print('========================\n');
  }

  // Obtener todas las transacciones para debug
  Future<void> debugAllTransactions() async {
    try {
      final userId = _pocketBaseService.currentUser?.id;
      final allRecords = await _pocketBaseService.pb.collection('transacciones').getFullList(
        filter: 'usuario_id = "$userId"',
        sort: '-created',
        expand: 'categoria_id',
      );

      print('=== TODAS LAS TRANSACCIONES DEL USUARIO ===');
      print('Total encontradas: ${allRecords.length}');
      for (var i = 0; i < allRecords.length; i++) {
        final record = allRecords[i];
        print('[$i] ID: ${record.id}');
        print('    Fecha BD: ${record.data['fecha']}');
        print('    Monto: ${record.data['monto']}');
        print('    Descripción: ${record.data['descripcion']}');
        print('    Tipo: ${record.data['tipo']}');
        print('    Created: ${record.created}');
        print('    ---');
      }
      print('==========================================\n');
    } catch (e) {
      print('Error en debug todas las transacciones: $e');
    }
  }

  // Métodos auxiliares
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

  void clearError() {
    _clearError();
    notifyListeners();
  }
}