import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/transaction_provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            final userName = authProvider.currentUser?.data['name'] ?? 'Usuario';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('KeyCash'),
                Text(
                  'Hola, $userName',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.account_circle),
            onSelected: (value) {
              if (value == 'logout') {
                context.read<AuthProvider>().signOut();
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('Cerrar Sesión'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Consumer<TransactionProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Fecha
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: const Text('Resumen de Hoy'),
                    subtitle: Text(_formatDate()),
                  ),
                ),
                const SizedBox(height: 16),

                // Resumen
                _buildSummaryCards(provider),
                const SizedBox(height: 16),

                // Botón registrar
                FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Próximamente: Registrar Movimiento')),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('REGISTRAR MOVIMIENTO'),
                ),
                const SizedBox(height: 24),

                // Transacciones
                Text(
                  'Últimos Movimientos',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                _buildTransactionsList(provider),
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
        Row(
          children: [
            Expanded(
              child: Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.trending_up, color: Colors.green.shade600),
                      const SizedBox(height: 8),
                      Text(
                        '\$${provider.ingresosHoy.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.green.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Ingresos'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.trending_down, color: Colors.red.shade600),
                      const SizedBox(height: 8),
                      Text(
                        '\$${provider.gastosHoy.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.red.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Gastos'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          color: provider.balanceHoy >= 0 ? Colors.blue.shade50 : Colors.orange.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Balance del Día'),
                    Text(
                      '\$${provider.balanceHoy.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: provider.balanceHoy >= 0 ? Colors.blue.shade600 : Colors.orange.shade600,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Icon(
                  provider.balanceHoy >= 0 ? Icons.account_balance_wallet : Icons.warning,
                  size: 32,
                  color: provider.balanceHoy >= 0 ? Colors.blue.shade600 : Colors.orange.shade600,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsList(TransactionProvider provider) {
    if (provider.transacciones.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.receipt_long,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'No hay movimientos hoy',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '¡Registra tu primer movimiento del día!',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: provider.transacciones.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final transaccion = provider.transacciones[index];
          final monto = (transaccion.data['monto'] as num).toDouble();
          final descripcion = transaccion.data['descripcion'] as String;
          final tipo = transaccion.data['tipo'] as String;
          final isIngreso = tipo == 'ingreso';

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: isIngreso ? Colors.green.shade100 : Colors.red.shade100,
              child: Icon(
                isIngreso ? Icons.add : Icons.remove,
                color: isIngreso ? Colors.green.shade600 : Colors.red.shade600,
              ),
            ),
            title: Text(descripcion),
            subtitle: Text(tipo),
            trailing: Text(
              '${isIngreso ? '+' : '-'}\$${monto.toStringAsFixed(0)}',
              style: TextStyle(
                color: isIngreso ? Colors.green.shade600 : Colors.red.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }
}