import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/reports_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import 'monthly_report_detail_page.dart';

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
            Consumer<ReportsProvider>(
              builder: (context, provider, child) {
                return IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.blue),
                  tooltip: 'Recargar datos',
                  onPressed: () async {
                    await provider.debugAndReload();

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Recargado: ${provider.cantidadTransacciones} transacciones | '
                                'Balance: Bs. ${provider.balance.toStringAsFixed(2)}',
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
                                'Gastos: ${provider.totalGastos}',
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
                  _buildYearSelector(context, provider),
                  const SizedBox(height: AppConstants.spacingLarge),

                  _buildYearTitle(provider),
                  const SizedBox(height: AppConstants.spacing),

                  // Selector de meses con estilo Material You (corregido overflow)
                  _buildMonthsMaterialYou(context, provider),

                  const SizedBox(height: AppConstants.spacingLarge),
                  _buildHintCard(context),

                  if (provider.error != null) _buildErrorCard(context, provider),

                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildYearSelector(BuildContext context, ReportsProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selecciona una gestión',
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButton<int>(
              value: provider.selectedYear,
              isExpanded: true,
              underline: Container(),
              icon: const Icon(Icons.keyboard_arrow_down),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
              items: provider.availableYears.map((year) {
                return DropdownMenuItem<int>(
                  value: year,
                  child: Text('$year'),
                );
              }).toList(),
              onChanged: (year) {
                if (year != null) {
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
    return const Text(
      'Gestión 2025',
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.success,
      ),
    );
  }

  // Grid de meses estilo Material You (CORREGIDO: sin overflow)
  Widget _buildMonthsMaterialYou(BuildContext context, ReportsProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    final currentMonth = DateTime.now().month;
    final currentYear = DateTime.now().year;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        // Columnas responsivas
        final int crossAxisCount = width >= 720
            ? 4
            : width >= 480
            ? 3
            : 2;

        // Dar más alto a cada tile para evitar desbordes verticales
        final double childAspectRatio = crossAxisCount == 4
            ? 1.05
            : crossAxisCount == 3
            ? 0.85
            : 0.9;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: childAspectRatio,
            crossAxisSpacing: AppConstants.spacing,
            mainAxisSpacing: AppConstants.spacing,
          ),
          itemCount: 12,
          itemBuilder: (context, index) {
            final monthNumber = index + 1;
            final monthName = ReportsProvider.monthNames[index];
            final isCurrent =
            (currentMonth == monthNumber && currentYear == provider.selectedYear);

            final Color bg =
            isCurrent ? scheme.primaryContainer : scheme.surfaceVariant;
            final Color fg =
            isCurrent ? scheme.onPrimaryContainer : scheme.onSurface;

            return Material(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  // Importante: envolver el detalle con su propio Provider
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider(
                        create: (_) => ReportsProvider(),
                        child: MonthlyReportDetailPage(
                          year: provider.selectedYear,
                          month: monthNumber,
                        ),
                      ),
                    ),
                  );
                },
                // CORREGIDO: usar Stack y colocar el chip "ACTUAL" superpuesto sin
                // consumir altura vertical del contenido principal.
                child: Stack(
                  children: [
                    // Contenido centrado con altura flexible
                    Padding(
                      padding: const EdgeInsets.all(AppConstants.spacing),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.insert_chart_outlined_rounded,
                              color: fg,
                              size: 24,
                            ),
                            const SizedBox(height: 6),
                            // Nombre del mes
                            Text(
                              monthName,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14, // un poco menor para evitar overflow
                                fontWeight: FontWeight.bold,
                                color: fg,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Fecha (último día del mes)
                            Text(
                              _getLastDayOfMonth(provider.selectedYear, monthNumber),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: fg.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Chip "ACTUAL" superpuesto (no suma altura)
                    if (isCurrent)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: scheme.primary.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            'ACTUAL',
                            style: TextStyle(
                              fontSize: 10,
                              color: scheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHintCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer.withOpacity(0.25),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: scheme.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Selecciona un mes para ver el reporte detallado en una nueva página.',
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, ReportsProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: AppConstants.spacing),
      child: Card(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacing),
          child: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: scheme.onErrorContainer,
              ),
              const SizedBox(width: AppConstants.spacingSmall),
              Expanded(
                child: Text(
                  provider.error!,
                  style: TextStyle(
                    color: scheme.onErrorContainer,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close,
                  color: scheme.onErrorContainer,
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

  String _getLastDayOfMonth(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return '$lastDay/${month.toString().padLeft(2, '0')}/$year';
  }
}