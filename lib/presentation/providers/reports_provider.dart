import 'package:flutter/foundation.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../data/services/pocketbase_service.dart';

class ReportsProvider with ChangeNotifier {
  final PocketBaseService _pocketBaseService = PocketBaseService();

  bool _isLoading = false;
  String? _error;
  int _selectedYear = DateTime.now().year;
  int? _selectedMonth;

  List<RecordModel> _transacciones = [];
  Map<String, dynamic> _resumenMensual = {};

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get selectedYear => _selectedYear;
  int? get selectedMonth => _selectedMonth;
  List<RecordModel> get transacciones => _transacciones;
  Map<String, dynamic> get resumenMensual => _resumenMensual;

  // Datos calculados
  double get totalIngresos => (_resumenMensual['totalIngresos'] as num?)?.toDouble() ?? 0.0;
  double get totalGastos => (_resumenMensual['totalGastos'] as num?)?.toDouble() ?? 0.0;
  double get balance => totalIngresos - totalGastos;
  int get cantidadTransacciones => (_resumenMensual['cantidadTransacciones'] as int?) ?? 0;

  // Lista de años disponibles
  List<int> get availableYears {
    final currentYear = DateTime.now().year;
    return [2023, 2024, 2025, 2026];
  }

  // Lista de meses en español
  static const List<String> monthNames = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
  ];

  // Seleccionar año
  void selectYear(int year) {
    print('📅 Seleccionando año: $year');
    _selectedYear = year;
    _selectedMonth = null;
    _transacciones.clear();
    _resumenMensual.clear();

    // FORZAR actualización inmediata
    notifyListeners();
    print('✅ Año seleccionado: $_selectedYear, UI actualizada');
  }

  // Seleccionar mes y cargar datos - CORREGIDO
  Future<void> selectMonth(int month) async {
    print('\n🔄 === SELECCIONANDO MES ===');
    print('Mes: $month (${monthNames[month - 1]})');
    print('Año: $_selectedYear');

    // PASO 1: Actualizar el mes seleccionado inmediatamente
    _selectedMonth = month;
    print('✅ Mes asignado: $_selectedMonth');

    // PASO 2: Forzar actualización de UI para mostrar selección
    notifyListeners();
    print('✅ UI actualizada para mostrar selección');

    // PASO 3: Cargar datos en background
    await loadMonthlyData();
  }

  // Cargar datos del mes seleccionado - VERSIÓN CORREGIDA CON NOTIFICACIONES EXPLÍCITAS
  Future<void> loadMonthlyData() async {
    if (_selectedMonth == null) {
      print('⚠️ No hay mes seleccionado');
      return;
    }

    print('\n🔄 === CARGANDO DATOS MENSUALES ===');
    print('Año: $_selectedYear, Mes: $_selectedMonth');

    // PASO 1: Establecer loading
    _setLoading(true);
    _clearError();
    print('✅ Loading establecido, UI debería mostrar spinner');

    try {
      // PASO 2: Verificar autenticación
      if (!_pocketBaseService.isAuthenticated) {
        throw Exception('Usuario no autenticado');
      }

      print('Usuario autenticado: ${_pocketBaseService.currentUser?.id}');

      // PASO 3: Llamar al servicio
      print('🔄 Llamando al servicio...');
      _resumenMensual = await _pocketBaseService.getResumenMensualCorregido(
        _selectedYear,
        _selectedMonth!,
      );

      // PASO 4: Asignar datos
      _transacciones = _resumenMensual['transacciones'] as List<RecordModel>;
      print('✅ Datos asignados localmente');

      // PASO 5: Log de verificación
      print('✅ DATOS CARGADOS EXITOSAMENTE:');
      print('   📊 Transacciones: ${_transacciones.length}');
      print('   💰 Ingresos: Bs. $totalIngresos');
      print('   💸 Gastos: Bs. $totalGastos');
      print('   📈 Balance: Bs. $balance');

      // PASO 6: Finalizar loading y notificar
      _setLoading(false);
      print('✅ Loading finalizado, UI debería mostrar datos');

      // PASO 7: Forzar una notificación adicional por si acaso
      Future.delayed(const Duration(milliseconds: 100), () {
        notifyListeners();
        print('✅ Notificación adicional enviada');
      });

    } catch (e) {
      print('❌ ERROR al cargar datos: $e');
      _setError('Error: ${e.toString()}');
      _setLoading(false);
      print('❌ Error establecido, loading finalizado');
    }
  }

  // Método para debugging y forzar recarga
  Future<void> debugAndReload() async {
    print('\n🔧 === FORZANDO RECARGA COMPLETA ===');

    if (_selectedMonth != null) {
      print('Mes seleccionado: $_selectedMonth');

      // Limpiar datos actuales
      _transacciones.clear();
      _resumenMensual.clear();
      notifyListeners();
      print('✅ Datos limpiados');

      // Esperar un poco
      await Future.delayed(const Duration(milliseconds: 200));

      // Recargar datos
      await loadMonthlyData();

      print('🔧 Estado final:');
      print('   - Transacciones: ${_transacciones.length}');
      print('   - Ingresos: $totalIngresos');
      print('   - Gastos: $totalGastos');
      print('   - Loading: $_isLoading');
      print('   - Error: $_error');
    } else {
      print('⚠️ No hay mes seleccionado para recargar');
    }

    print('================================\n');
  }

  // Debug completo
  Future<void> debugMonthlyData() async {
    print('\n🔍 === DEBUG COMPLETO REPORTES ===');
    print('✅ Usuario autenticado: ${_pocketBaseService.isAuthenticated}');
    print('👤 Usuario ID: ${_pocketBaseService.currentUser?.id}');
    print('📅 Año seleccionado: $_selectedYear');
    print('📅 Mes seleccionado: $_selectedMonth');
    print('📊 Transacciones cargadas: ${_transacciones.length}');
    print('💰 Ingresos: Bs. $totalIngresos');
    print('💸 Gastos: Bs. $totalGastos');
    print('📈 Balance: Bs. $balance');
    print('🔄 Loading: $_isLoading');

    if (_error != null) {
      print('❌ Error: $_error');
    }

    // Estado de los datos internos
    print('\n🔍 Estado interno:');
    print('_resumenMensual keys: ${_resumenMensual.keys.toList()}');
    print('_transacciones length: ${_transacciones.length}');

    if (_selectedMonth != null) {
      print('\n🔄 Forzando recarga de datos...');
      await debugAndReload();
    }

    print('===================================\n');
  }

  // Obtener datos por categoría
  Map<String, Map<String, dynamic>> getCategorySummary() {
    final summary = <String, Map<String, dynamic>>{};

    for (final transaccion in _transacciones) {
      final categoria = transaccion.expand['categoria_id']?.isNotEmpty == true
          ? transaccion.expand['categoria_id']?.first
          : null;

      final categoriaNombre = categoria?.data['nombre'] as String? ?? 'Sin categoría';
      final categoriaColor = categoria?.data['color'] as String? ?? '#9E9E9E';
      final monto = (transaccion.data['monto'] as num).toDouble();
      final tipo = transaccion.data['tipo'] as String;

      if (!summary.containsKey(categoriaNombre)) {
        summary[categoriaNombre] = {
          'nombre': categoriaNombre,
          'color': categoriaColor,
          'ingresos': 0.0,
          'gastos': 0.0,
          'total': 0.0,
          'transacciones': 0,
        };
      }

      if (tipo == 'ingreso') {
        summary[categoriaNombre]!['ingresos'] =
            (summary[categoriaNombre]!['ingresos'] as double) + monto;
      } else {
        summary[categoriaNombre]!['gastos'] =
            (summary[categoriaNombre]!['gastos'] as double) + monto;
      }

      summary[categoriaNombre]!['total'] =
          (summary[categoriaNombre]!['ingresos'] as double) -
              (summary[categoriaNombre]!['gastos'] as double);

      summary[categoriaNombre]!['transacciones'] =
          (summary[categoriaNombre]!['transacciones'] as int) + 1;
    }

    return summary;
  }

  // Métodos auxiliares CORREGIDOS
  void _setLoading(bool loading) {
    _isLoading = loading;
    print('🔄 Loading cambiado a: $_isLoading');
    notifyListeners();
    print('✅ Notificación enviada por loading');
  }

  void _setError(String error) {
    _error = error;
    print('❌ Error establecido: $_error');
    notifyListeners();
    print('✅ Notificación enviada por error');
  }

  void _clearError() {
    if (_error != null) {
      _error = null;
      print('✅ Error limpiado');
    }
  }

  void clearError() {
    _clearError();
    notifyListeners();
  }

  void clearSelection() {
    _selectedMonth = null;
    _transacciones.clear();
    _resumenMensual.clear();
    notifyListeners();
    print('✅ Selección limpiada');
  }

  // Método para forzar actualización de UI
  void forceUpdate() {
    print('🔄 Forzando actualización de UI...');
    notifyListeners();
    print('✅ Actualización forzada enviada');
  }

}