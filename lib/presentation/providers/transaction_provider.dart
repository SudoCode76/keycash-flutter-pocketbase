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

  // Obtener transacciones de hoy - CORREGIDO
  Future<void> loadTodayTransactions() async {
    _setLoading(true);
    _clearError();

    try {
      final today = DateTime.now();
      final todayString = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      print('=== DEBUG INFO ===');
      print('Usuario ID: ${_pocketBaseService.currentUser?.id}');
      print('Fecha buscada: $todayString');

      // USAR SINTAXIS CORRECTA DE FILTRO
      final userId = _pocketBaseService.currentUser?.id;
      final filter = 'usuario_id = "$userId" && fecha >= "$todayString 00:00:00" && fecha <= "$todayString 23:59:59"';

      print('Filtro completo: $filter');

      final records = await _pocketBaseService.pb.collection('transacciones').getFullList(
        filter: filter,
        sort: '-created',
        expand: 'categoria_id',
      );

      print('Query ejecutado exitosamente');
      print('Transacciones encontradas: ${records.length}');
      for (var record in records) {
        print('- ID: ${record.id}');
        print('- Monto: ${record.data['monto']}');
        print('- Fecha: ${record.data['fecha']}');
        print('- Usuario: ${record.data['usuario_id']}');
        print('- Descripción: ${record.data['descripcion']}');
      }

      _transacciones = records;
      _calcularTotalesHoy();
      _setLoading(false);
    } catch (e) {
      print('Error al cargar transacciones: $e');
      _setError('Error al cargar transacciones: ${e.toString()}');
      _setLoading(false);
    }
  }

  // Calcular totales del día
  void _calcularTotalesHoy() {
    double ingresos = 0.0;
    double gastos = 0.0;

    for (final transaccion in _transacciones) {
      final monto = (transaccion.data['monto'] as num).toDouble();
      final tipo = transaccion.data['tipo'] as String;

      if (tipo == 'ingreso') {
        ingresos += monto;
      } else {
        gastos += monto;
      }
    }

    _ingresosHoy = ingresos;
    _gastosHoy = gastos;
    print('Ingresos hoy: $_ingresosHoy, Gastos hoy: $_gastosHoy');
  }

  // Obtener categorías
  Future<void> loadCategorias() async {
    try {
      print('Cargando categorías...');
      final records = await _pocketBaseService.getCategorias();
      print('Categorías encontradas: ${records.length}');
      _categorias = records;
      notifyListeners();
    } catch (e) {
      print('Error al cargar categorías: $e');
      _setError('Error al cargar categorías: ${e.toString()}');
    }
  }

  // Crear nueva transacción
  Future<bool> createTransaccion({
    required double monto,
    required String descripcion,
    required String tipo,
    required String categoriaId,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      await _pocketBaseService.createTransaccion(
        monto: monto,
        descripcion: descripcion,
        fecha: DateTime.now(),
        tipo: tipo,
        categoriaId: categoriaId,
      );

      // Recargar transacciones después de crear una nueva
      await loadTodayTransactions();
      return true;
    } catch (e) {
      _setError('Error al crear transacción: ${e.toString()}');
      _setLoading(false);
      return false;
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