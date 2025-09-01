import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';

class HomePage extends StatefulWidget {
  final Function(int)? onNavigateToTab; // Callback para navegación

  const HomePage({
    super.key,
    this.onNavigateToTab,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final provider = Provider.of<TransactionProvider>(context, listen: false);
    await Future.wait([
      provider.loadTodayTransactions(),
      provider.loadCategorias(),
    ]);
  }

  // Método para navegar a una pestaña específica
  void _navigateToTab(int tabIndex) {
    if (widget.onNavigateToTab != null) {
      widget.onNavigateToTab!(tabIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            final userName = authProvider.currentUser?.data['name'] ?? 'Usuario';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KeyCash',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Hola, $userName',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            );
          },
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // BOTÓN DE DEBUG MEJORADO
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.developer_mode, color: Colors.green),
              tooltip: 'Herramientas de desarrollo',
              onSelected: (value) async {
                final provider = context.read<TransactionProvider>();

                switch (value) {
                  case 'debug_complete':
                    await provider.debugCompleteInfo();
                    break;
                  case 'debug_transactions':
                    await provider.debugAllTransactions();
                    break;
                  case 'test_methods':
                    await provider.testBothMethods();
                    break;
                  case 'reload_data':
                    await _loadData();
                    break;
                }

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('🔧 $value ejecutado'),
                          Text('📊 Transacciones: ${provider.transacciones.length}'),
                          Text('💰 Ingresos: Bs. ${provider.ingresosHoy}'),
                          Text('💸 Gastos: Bs. ${provider.gastosHoy}'),
                          Text('📈 Balance: Bs. ${provider.balanceHoy}'),
                        ],
                      ),
                      backgroundColor: Colors.green.shade700,
                      duration: const Duration(seconds: 5),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'debug_complete',
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Debug Completo'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'debug_transactions',
                  child: Row(
                    children: [
                      Icon(Icons.list_alt, color: Colors.orange),
                      SizedBox(width: 8),
                      Text('Ver Todas las Transacciones'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'test_methods',
                  child: Row(
                    children: [
                      Icon(Icons.science, color: Colors.purple),
                      SizedBox(width: 8),
                      Text('Probar Métodos'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'reload_data',
                  child: Row(
                    children: [
                      Icon(Icons.refresh, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Recargar Datos'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.notifications_outlined),
              color: AppColors.primary,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Próximamente: Notificaciones'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primary,
        child: Consumer<TransactionProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text('Cargando tus movimientos...'),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(AppConstants.spacing),
              children: [
                // Resumen financiero
                _buildSummaryCards(provider),
                const SizedBox(height: AppConstants.spacingLarge),

                // Acciones rápidas (solo Registrar y Reportes)
                _buildQuickActions(),
                const SizedBox(height: AppConstants.spacingLarge),

                // Encabezado de transacciones (responsivo)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 360;
                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Movimientos de Hoy',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (provider.transacciones.isNotEmpty)
                          isNarrow
                              ? IconButton(
                            onPressed: () => _navigateToTab(2),
                            icon: const Icon(Icons.arrow_forward),
                            tooltip: 'Ver reportes',
                          )
                              : TextButton.icon(
                            onPressed: () => _navigateToTab(2),
                            icon: const Icon(Icons.arrow_forward, size: 16),
                            label: const Text('Ver reportes'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 36),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppConstants.spacingSmall),

                // Lista de transacciones
                _buildTransactionsList(provider),

                // Error display
                if (provider.error != null) _buildErrorCard(provider),

                // Espacio extra al final
                const SizedBox(height: 100),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCards(TransactionProvider provider) {
    return Column(
      children: [
        // Tarjetas de Ingresos y Gastos
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Ingresos',
                amount: provider.ingresosHoy,
                icon: Icons.trending_up,
                color: AppColors.success,
                isIncome: true,
              ),
            ),
            const SizedBox(width: AppConstants.spacingSmall),
            Expanded(
              child: _buildSummaryCard(
                title: 'Gastos',
                amount: provider.gastosHoy,
                icon: Icons.trending_down,
                color: AppColors.error,
                isIncome: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingSmall),

        // Tarjeta de Balance
        Card(
          elevation: 3,
          child: Container(
            padding: const EdgeInsets.all(AppConstants.spacing),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: provider.balanceHoy >= 0
                    ? [AppColors.info, AppColors.info.withOpacity(0.7)]
                    : [AppColors.warning, AppColors.warning.withOpacity(0.7)],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Balance del Día',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bs. ${provider.balanceHoy.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    provider.balanceHoy >= 0
                        ? Icons.account_balance_wallet
                        : Icons.warning_outlined,
                    size: 32,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
    required bool isIncome,
  }) {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacing),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: color.withOpacity(0.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'HOY',
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSmall),
            Text(
              'Bs. ${amount.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Dos columnas fijas (Registrar y Reportes)
            const columns = 2;
            const spacing = AppConstants.spacingSmall;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flash_on, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Acciones Rápidas',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacing),

                // Solo dos acciones: Registrar y Reportes
                Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _buildQuickActionButton(
                        icon: Icons.add_circle_outline,
                        label: 'Registrar',
                        color: AppColors.primary,
                        onTap: () => _navigateToTab(1),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _buildQuickActionButton(
                        icon: Icons.analytics_outlined,
                        label: 'Reportes',
                        color: AppColors.info,
                        onTap: () => _navigateToTab(2),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsList(TransactionProvider provider) {
    if (provider.transacciones.isEmpty) {
      return Card(
        elevation: 2,
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spacingLarge),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Theme.of(context).colorScheme.surface,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.receipt_long_outlined,
                  size: 48,
                  color: AppColors.primary.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: AppConstants.spacing),
              Text(
                'No hay movimientos hoy',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSmall),
              Text(
                '¡Comienza registrando tu primer movimiento del día!',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.spacing),
              ElevatedButton.icon(
                onPressed: () {
                  // Navegar directamente a la pestaña "Registrar"
                  _navigateToTab(1);
                },
                icon: const Icon(Icons.add),
                label: const Text('Registrar Movimiento'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Column(
        children: [
          // Header de la lista
          Container(
            padding: const EdgeInsets.all(AppConstants.spacing),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.history, color: AppColors.primary),
                const SizedBox(width: AppConstants.spacingSmall),
                Text(
                  'Historial',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Lista de transacciones
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: provider.transacciones.take(5).length, // Mostrar máximo 5
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              final transaccion = provider.transacciones[index];
              final monto = (transaccion.data['monto'] as num).toDouble();
              final descripcion = transaccion.data['descripcion'] as String;
              final tipo = transaccion.data['tipo'] as String;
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
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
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
                    Text(
                      categoriaNombre,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIngreso ? '+' : '-'}Bs. ${monto.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: isIngreso ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _formatTime(transaccion.created),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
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

  Widget _buildErrorCard(TransactionProvider provider) {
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Error al cargar datos',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      provider.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.refresh,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                onPressed: _loadData,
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

  String _formatTime(String createdString) {
    try {
      final created = DateTime.parse(createdString);
      return '${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Ahora';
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