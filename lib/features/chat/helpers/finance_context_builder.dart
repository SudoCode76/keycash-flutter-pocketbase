import 'package:intl/intl.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../../data/services/pocketbase_service.dart';

// Construye un "contexto financiero" compacto para enviar al modelo.
// Enviamos datos agregados del mes actual y anterior, top categorías y top gastos.
class FinanceContextBuilder {
  static const int topNCategorias = 5;
  static const int topNGastos = 5;

  static Future<String> buildMonthlyContext() async {
    final pb = PocketBaseService();
    if (!pb.isAuthenticated) {
      return 'Usuario no autenticado. No hay datos disponibles.';
    }

    final moneda = (pb.currentUser?.data['moneda'] as String?) ?? 'BOB';
    final now = DateTime.now();
    final curYear = now.year;
    final curMonth = now.month;
    final prev = DateTime(now.year, now.month - 1, 1);
    final prevYear = prev.year;
    final prevMonth = prev.month;

    // Mes actual
    final cur = await pb.getResumenMensualCorregido(curYear, curMonth);
    final curTrans = (cur['transacciones'] as List<RecordModel>?) ?? [];
    final curIngresos = (cur['totalIngresos'] as double?) ?? 0.0;
    final curGastos = (cur['totalGastos'] as double?) ?? 0.0;
    final curBalance = (cur['balance'] as double?) ?? 0.0;

    // Mes anterior
    final prevRes = await pb.getResumenMensualCorregido(prevYear, prevMonth);
    final prevIngresos = (prevRes['totalIngresos'] as double?) ?? 0.0;
    final prevGastos = (prevRes['totalGastos'] as double?) ?? 0.0;
    final prevBalance = (prevRes['balance'] as double?) ?? 0.0;

    // Agregado por categoría
    final categoryAgg = <String, _CatAgg>{};
    for (final r in curTrans) {
      final monto = (r.data['monto'] as num?)?.toDouble() ?? 0.0;
      final tipo = (r.data['tipo'] as String?) ?? '';
      final categoria = r.expand['categoria_id']?.isNotEmpty == true
          ? r.expand['categoria_id']!.first
          : null;
      final catName = (categoria?.data['nombre'] as String?) ?? 'Sin categoría';

      final agg = categoryAgg.putIfAbsent(catName, () => _CatAgg(catName));
      if (tipo == 'ingreso') {
        agg.ingresos += monto;
      } else {
        agg.gastos += monto;
      }
      agg.count += 1;
    }

    final totalAbs = (curIngresos + curGastos).abs();
    final sortedCats = categoryAgg.values.toList()
      ..sort((a, b) => (b.totalAbs).compareTo(a.totalAbs));
    final topCats = sortedCats.take(topNCategorias).toList();

    // Top gastos (valor alto)
    final gastosList = curTrans
        .where((r) => (r.data['tipo'] as String?) == 'gasto')
        .map((r) {
      final monto = (r.data['monto'] as num?)?.toDouble() ?? 0.0;
      final fechaStr = (r.data['fecha'] as String?) ?? '';
      DateTime? fecha;
      try {
        fecha = DateTime.parse(fechaStr);
      } catch (_) {}
      final categoria = r.expand['categoria_id']?.isNotEmpty == true
          ? r.expand['categoria_id']!.first
          : null;
      final catName = (categoria?.data['nombre'] as String?) ?? 'Sin categoría';
      final desc = (r.data['descripcion'] as String?) ?? '';
      return _GastoItem(monto: monto, fecha: fecha, categoria: catName, descripcion: desc);
    })
        .toList()
      ..sort((a, b) => b.monto.compareTo(a.monto));
    final topGastos = gastosList.take(topNGastos).toList();

    String f(double v) => v.toStringAsFixed(2);
    String md(DateTime? d) => d == null ? '' : DateFormat('dd/MM/yyyy').format(d);
    String monthName(int y, int m) {
      const months = [
        'Enero','Febrero','Marzo','Abril','Mayo','Junio',
        'Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'
      ];
      return '${months[m - 1]} $y';
    }

    final curLabel = monthName(curYear, curMonth);
    final prevLabel = monthName(prevYear, prevMonth);

    final catLines = topCats.map((c) {
      final pct = totalAbs > 0 ? (c.totalAbs / totalAbs * 100) : 0;
      return '- ${c.nombre}: Ingresos ${f(c.ingresos)} $moneda, Gastos ${f(c.gastos)} $moneda, ${c.count} trans., ${pct.toStringAsFixed(1)}%';
    }).join('\n');

    final gastoLines = topGastos.map((g) {
      final fechaTxt = md(g.fecha);
      return '- ${g.categoria}: -${f(g.monto)} $moneda${fechaTxt.isNotEmpty ? ' ($fechaTxt)' : ''}${g.descripcion.isNotEmpty ? ' — ${_truncate(g.descripcion, 40)}' : ''}';
    }).join('\n');

    return '''
Moneda: $moneda

Periodo actual ($curLabel):
- Ingresos: ${f(curIngresos)} $moneda
- Gastos: ${f(curGastos)} $moneda
- Balance: ${f(curBalance)} $moneda

Periodo anterior ($prevLabel):
- Ingresos: ${f(prevIngresos)} $moneda
- Gastos: ${f(prevGastos)} $moneda
- Balance: ${f(prevBalance)} $moneda

Top categorías del periodo actual (máx $topNCategorias):
$catLines

Gastos más altos del periodo actual (máx $topNGastos):
$gastoLines
'''.trim();
  }

  static String _truncate(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}

class _CatAgg {
  final String nombre;
  double ingresos = 0;
  double gastos = 0;
  int count = 0;

  _CatAgg(this.nombre);

  double get totalAbs => ingresos.abs() + gastos.abs();
}

class _GastoItem {
  final double monto;
  final DateTime? fecha;
  final String categoria;
  final String descripcion;

  _GastoItem({
    required this.monto,
    required this.fecha,
    required this.categoria,
    required this.descripcion,
  });
}