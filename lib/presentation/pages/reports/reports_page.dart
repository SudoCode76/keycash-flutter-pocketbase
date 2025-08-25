import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../providers/reports_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ChangeNotifierProvider(
      create: (_) => ReportsProvider(),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        appBar: AppBar(
          title: const Text(
            'Reportes Mensuales',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          actions: [
            // Botón de recarga forzada
            Consumer<ReportsProvider>(
              builder: (context, provider, child) {
                return IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.blue),
                  tooltip: 'Recargar datos',
                  onPressed: () async {
                    print('🔄 Usuario presionó recarga forzada');
                    await provider.debugAndReload();

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Recargado: ${provider.cantidadTransacciones} transacciones | '
                                  'Balance: Bs. ${provider.balance.toStringAsFixed(2)}'
                          ),
                          backgroundColor: Colors.blue.shade700,
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  },
                );
              },
            ),
            // Botón de debug
            Consumer<ReportsProvider>(
              builder: (context, provider, child) {
                return IconButton(
                  icon: const Icon(Icons.bug_report, color: Colors.green),
                  tooltip: 'Debug completo',
                  onPressed: () async {
                    await provider.debugMonthlyData();

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Debug: ${provider.cantidadTransacciones} transacciones | '
                                  'Ingresos: ${provider.totalIngresos} | '
                                  'Gastos: ${provider.totalGastos}'
                          ),
                          backgroundColor: Colors.green.shade700,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ],
        ),
        body: Consumer<ReportsProvider>(
          builder: (context, provider, child) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacing),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header con balance
                  _buildBalanceCard(),
                  const SizedBox(height: AppConstants.spacingLarge),

                  // Selector de año
                  _buildYearSelector(provider),
                  const SizedBox(height: AppConstants.spacingLarge),

                  // Título del año
                  _buildYearTitle(provider),
                  const SizedBox(height: AppConstants.spacing),

                  // Grid de meses
                  _buildMonthsGrid(provider),

                  // Debug info azul
                  if (provider.selectedMonth != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🔍 DEBUG - ${ReportsProvider.monthNames[provider.selectedMonth! - 1]} ${provider.selectedYear}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade800,
                              ),
                            ),
                            Text('Transacciones: ${provider.cantidadTransacciones}'),
                            Text('Ingresos: Bs. ${provider.totalIngresos}'),
                            Text('Gastos: Bs. ${provider.totalGastos}'),
                            Text('Balance: Bs. ${provider.balance}'),
                            Text('Loading: ${provider.isLoading}'),
                            if (provider.error != null)
                              Text('Error: ${provider.error}',
                                  style: const TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Debug info ROJA - Valores en tiempo real
                  if (provider.selectedMonth != null) ...[
                    const SizedBox(height: 8),
                    Card(
                      color: Colors.red.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🔴 VALORES EN TIEMPO REAL:',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade800
                              ),
                            ),
                            Text('totalIngresos getter: ${provider.totalIngresos}'),
                            Text('totalGastos getter: ${provider.totalGastos}'),
                            Text('balance getter: ${provider.balance}'),
                            Text('resumenMensual keys: ${provider.resumenMensual.keys.toList()}'),
                            Text('transacciones.length: ${provider.transacciones.length}'),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                ElevatedButton(
                                  onPressed: () => provider.forceUpdate(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('FORZAR UPDATE'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () async {
                                    if (provider.selectedMonth != null) {
                                      await provider.loadMonthlyData();
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('RECARGAR'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Mostrar reporte si hay datos
                  if (provider.selectedMonth != null) ...[
                    const SizedBox(height: AppConstants.spacingLarge),
                    _buildMonthlyReport(provider),
                  ],

                  // Error display
                  if (provider.error != null) _buildErrorCard(provider),

                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBalanceCard() {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacing),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.info.withOpacity(0.1),
              AppColors.primary.withOpacity(0.1),
            ],
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: AppConstants.spacing),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Caja de Ahorro',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    'Nº 3502041176',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              'Bs. 0.69',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYearSelector(ReportsProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selecciona una gestión',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButton<int>(
              value: provider.selectedYear,
              isExpanded: true,
              underline: Container(),
              icon: const Icon(Icons.keyboard_arrow_down),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
              items: provider.availableYears.map((year) {
                return DropdownMenuItem<int>(
                  value: year,
                  child: Text('$year'),
                );
              }).toList(),
              onChanged: (year) {
                if (year != null) {
                  print('🔄 Usuario seleccionó año: $year');
                  provider.selectYear(year);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYearTitle(ReportsProvider provider) {
    return Text(
      'Gestión ${provider.selectedYear}',
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.success,
      ),
    );
  }

  Widget _buildMonthsGrid(ReportsProvider provider) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.8,
        crossAxisSpacing: AppConstants.spacing,
        mainAxisSpacing: AppConstants.spacing,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        final monthNumber = index + 1;
        final monthName = ReportsProvider.monthNames[index];
        final isSelected = provider.selectedMonth == monthNumber;
        final isCurrentMonth = DateTime.now().month == monthNumber &&
            DateTime.now().year == provider.selectedYear;

        return InkWell(
          onTap: () {
            print('👆 Usuario clickeó en: $monthName ($monthNumber)');
            provider.selectMonth(monthNumber);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(AppConstants.spacing),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withOpacity(0.1)
                  : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant.withOpacity(0.3),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected ? [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ] : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Estado de\ncuenta',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  monthName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppColors.primary : AppColors.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _getLastDayOfMonth(provider.selectedYear, monthNumber),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                if (isCurrentMonth) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.info,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'ACTUAL',
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMonthlyReport(ReportsProvider provider) {
    if (provider.isLoading) {
      return Card(
        child: Container(
          padding: const EdgeInsets.all(40),
          child: const Center(
            child: Column(
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text('Cargando datos del mes...'),
              ],
            ),
          ),
        ),
      );
    }

    if (provider.transacciones.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          child: Column(
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 48,
                color: AppColors.onSurfaceVariant.withOpacity(0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'No hay movimientos en ${ReportsProvider.monthNames[provider.selectedMonth! - 1]}',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Los movimientos que registres aparecerán aquí',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título del reporte
        Row(
          children: [
            const Icon(Icons.assessment, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              'Reporte de ${ReportsProvider.monthNames[provider.selectedMonth! - 1]} ${provider.selectedYear}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacing),

        // Resumen financiero
        _buildMonthlySummary(provider),
        const SizedBox(height: AppConstants.spacing),

        // Resumen por categorías
        _buildCategorySummary(provider),
        const SizedBox(height: AppConstants.spacing),

        // Lista de transacciones
        _buildTransactionsList(provider),
      ],
    );
  }

  Widget _buildMonthlySummary(ReportsProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.trending_up, color: AppColors.success, size: 24),
                        const SizedBox(height: 8),
                        Text(
                          'Bs. ${provider.totalIngresos.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                          ),
                        ),
                        const Text(
                          'Ingresos',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.success,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.spacing),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.trending_down, color: AppColors.error, size: 24),
                        const SizedBox(height: 8),
                        Text(
                          'Bs. ${provider.totalGastos.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.error,
                          ),
                        ),
                        const Text(
                          'Gastos',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacing),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacing),
              decoration: BoxDecoration(
                color: provider.balance >= 0
                    ? AppColors.success.withOpacity(0.1)
                    : AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        provider.balance >= 0
                            ? Icons.account_balance_wallet
                            : Icons.warning,
                        color: provider.balance >= 0
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Balance del mes',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: provider.balance >= 0
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Bs. ${provider.balance.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: provider.balance >= 0
                          ? AppColors.success
                          : AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySummary(ReportsProvider provider) {
    final categoryData = provider.getCategorySummary();

    if (categoryData.isEmpty) return Container();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.pie_chart, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Resumen por categorías',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacing),
            ...categoryData.entries.map((entry) {
              final data = entry.value;
              final color = Color(int.parse(
                  (data['color'] as String).replaceAll('#', '0xFF')
              ));

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data['nombre'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    Text(
                      '${data['transacciones']} mov.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Bs. ${(data['total'] as double).toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: (data['total'] as double) >= 0
                            ? AppColors.success
                            : AppColors.error,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsList(ReportsProvider provider) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spacing),
            child: Row(
              children: [
                const Icon(Icons.list_alt, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Transacciones (${provider.transacciones.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: provider.transacciones.length,
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              final transaccion = provider.transacciones[index];
              final monto = (transaccion.data['monto'] as num).toDouble();
              final descripcion = transaccion.data['descripcion'] as String;
              final tipo = transaccion.data['tipo'] as String;
              final fecha = transaccion.data['fecha'] as String;
              final isIngreso = tipo == 'ingreso';

              // Obtener información de la categoría
              final categoria = transaccion.expand['categoria_id']?.isNotEmpty == true
                  ? transaccion.expand['categoria_id']?.first
                  : null;
              final categoriaNombre = categoria?.data['nombre'] as String? ?? 'Sin categoría';
              final categoriaColor = categoria?.data['color'] != null
                  ? Color(int.parse((categoria!.data['color'] as String).replaceAll('#', '0xFF')))
                  : Colors.grey;

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacing,
                  vertical: AppConstants.spacingSmall,
                ),
                leading: CircleAvatar(
                  backgroundColor: isIngreso
                      ? AppColors.success.withOpacity(0.2)
                      : AppColors.error.withOpacity(0.2),
                  child: Icon(
                    isIngreso ? Icons.add : Icons.remove,
                    color: isIngreso ? AppColors.success : AppColors.error,
                    size: 20,
                  ),
                ),
                title: Text(
                  descripcion,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: categoriaColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(categoriaNombre),
                    const SizedBox(width: 8),
                    Text(
                      _formatDate(fecha),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                trailing: Text(
                  '${isIngreso ? '+' : '-'}Bs. ${monto.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: isIngreso ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  _showTransactionDetails(context, transaccion);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(ReportsProvider provider) {
    return Container(
      margin: const EdgeInsets.only(top: AppConstants.spacing),
      child: Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacing),
          child: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              const SizedBox(width: AppConstants.spacingSmall),
              Expanded(
                child: Text(
                  provider.error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                onPressed: () {
                  provider.clearError();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTransactionDetails(BuildContext context, RecordModel transaccion) {
    final monto = (transaccion.data['monto'] as num).toDouble();
    final descripcion = transaccion.data['descripcion'] as String;
    final tipo = transaccion.data['tipo'] as String;
    final fecha = transaccion.data['fecha'] as String;
    final isIngreso = tipo == 'ingreso';

    final categoria = transaccion.expand['categoria_id']?.isNotEmpty == true
        ? transaccion.expand['categoria_id']?.first
        : null;
    final categoriaNombre = categoria?.data['nombre'] as String? ?? 'Sin categoría';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: isIngreso
                      ? AppColors.success.withOpacity(0.2)
                      : AppColors.error.withOpacity(0.2),
                  child: Icon(
                    isIngreso ? Icons.trending_up : Icons.trending_down,
                    color: isIngreso ? AppColors.success : AppColors.error,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        descripcion,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${isIngreso ? '+' : '-'}Bs. ${monto.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: isIngreso ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildDetailRow('Tipo', isIngreso ? 'Ingreso' : 'Gasto'),
            _buildDetailRow('Categoría', categoriaNombre),
            _buildDetailRow('Fecha', _formatDateDetail(fecha)),
            _buildDetailRow('ID', transaccion.id),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Cerrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  String _getLastDayOfMonth(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return '$lastDay/${month.toString().padLeft(2, '0')}/$year';
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  String _formatDateDetail(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final months = [
        'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
        'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
      ];
      return '${date.day} de ${months[date.month - 1]} de ${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}