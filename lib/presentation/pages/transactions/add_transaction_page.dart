import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/transaction_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> with AutomaticKeepAliveClientMixin {
  final _formKey = GlobalKey<FormState>();
  final _montoController = TextEditingController();
  final _descripcionController = TextEditingController();

  String _tipoSeleccionado = 'gasto';
  String? _categoriaSeleccionada;
  DateTime _fechaSeleccionada = DateTime.now();

  @override
  bool get wantKeepAlive => true; // Mantener el estado del formulario

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadCategorias();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Necesario para AutomaticKeepAliveClientMixin

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text('Registrar Movimiento'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelpDialog(context),
          ),
        ],
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spacing),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [


                  // Selector de tipo con mejor diseño
                  _buildTypeSelector(),
                  const SizedBox(height: AppConstants.spacing),

                  // Monto con validación mejorada
                  _buildMontoField(),
                  const SizedBox(height: AppConstants.spacing),

                  // Descripción
                  _buildDescripcionField(),
                  const SizedBox(height: AppConstants.spacing),

                  // Categoría con filtrado - CORREGIDO
                  _buildCategoriaField(provider),
                  const SizedBox(height: AppConstants.spacing),

                  // Fecha con mejor selector
                  _buildFechaField(),
                  const SizedBox(height: AppConstants.spacingLarge),

                  // Botón guardar mejorado
                  _buildSaveButton(provider),

                  // Error display mejorado
                  if (provider.error != null) _buildErrorCard(provider.error!),
                ],
              ),
            ),
          );
        },
      ),
    );
  }



  Widget _buildTypeSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.swap_horiz, color: AppColors.primary),
                const SizedBox(width: AppConstants.spacingSmall),
                Text(
                  'Tipo de movimiento',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacing),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _tipoSeleccionado = 'gasto';
                        _categoriaSeleccionada = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _tipoSeleccionado == 'gasto'
                            ? AppColors.error.withOpacity(0.1)
                            : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _tipoSeleccionado == 'gasto'
                              ? AppColors.error
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.trending_down,
                            color: _tipoSeleccionado == 'gasto'
                                ? AppColors.error
                                : Colors.grey,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Gasto',
                            style: TextStyle(
                              color: _tipoSeleccionado == 'gasto'
                                  ? AppColors.error
                                  : Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.spacing),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _tipoSeleccionado = 'ingreso';
                        _categoriaSeleccionada = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _tipoSeleccionado == 'ingreso'
                            ? AppColors.success.withOpacity(0.1)
                            : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _tipoSeleccionado == 'ingreso'
                              ? AppColors.success
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.trending_up,
                            color: _tipoSeleccionado == 'ingreso'
                                ? AppColors.success
                                : Colors.grey,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ingreso',
                            style: TextStyle(
                              color: _tipoSeleccionado == 'ingreso'
                                  ? AppColors.success
                                  : Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMontoField() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: TextFormField(
          controller: _montoController,
          decoration: InputDecoration(
            labelText: 'Monto',
            hintText: 'Ej: 150.00',
            prefixIcon: const Icon(Icons.attach_money),
            suffixText: 'BOB',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
          ],
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Ingresa el monto';
            }
            final monto = double.tryParse(value);
            if (monto == null) {
              return 'Ingresa un monto válido';
            }
            if (monto <= 0) {
              return 'El monto debe ser mayor a 0';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildDescripcionField() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: TextFormField(
          controller: _descripcionController,
          decoration: InputDecoration(
            labelText: 'Descripción',
            hintText: 'Ej: Almuerzo en restaurante',
            prefixIcon: const Icon(Icons.description),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
          ),
          maxLines: 2,
          maxLength: 100,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Ingresa una descripción';
            }
            if (value.trim().length < 3) {
              return 'La descripción debe tener al menos 3 caracteres';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildCategoriaField(TransactionProvider provider) {
    final categoriasFiltered = provider.categorias
        .where((cat) => cat.data['tipo'] == _tipoSeleccionado)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: DropdownButtonFormField<String>(
          value: _categoriaSeleccionada,
          decoration: InputDecoration(
            labelText: 'Categoría',
            prefixIcon: const Icon(Icons.category),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          hint: Text('Selecciona una categoría de ${_tipoSeleccionado}'),
          isExpanded: true, // AGREGADO - Esto evita el overflow
          items: categoriasFiltered.map((categoria) {
            final color = Color(int.parse(
                (categoria.data['color'] as String).replaceAll('#', '0xFF')
            ));

            return DropdownMenuItem<String>(
              value: categoria.id,
              child: Row(
                mainAxisSize: MainAxisSize.min, // AGREGADO
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded( // AGREGADO - Envuelve el texto
                    child: Text(
                      categoria.data['nombre'] as String,
                      overflow: TextOverflow.ellipsis, // AGREGADO
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _categoriaSeleccionada = value;
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Selecciona una categoría';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildFechaField() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacing),
        child: InkWell(
          onTap: _selectDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, color: AppColors.primary),
                const SizedBox(width: AppConstants.spacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Fecha',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _formatDate(_fechaSeleccionada),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton(TransactionProvider provider) {
    return Card(
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary,
              AppColors.primary.withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: provider.isLoading ? null : _saveTransaction,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (provider.isLoading) ...[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Guardando...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ] else ...[
                    const Icon(Icons.save, color: Colors.white),
                    const SizedBox(width: 12),
                    const Text(
                      'Guardar Movimiento',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(String error) {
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
                  error,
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
                  context.read<TransactionProvider>().clearError();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _fechaSeleccionada) {
      setState(() {
        _fechaSeleccionada = picked;
      });
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    // Limpiar error anterior
    context.read<TransactionProvider>().clearError();

    final provider = context.read<TransactionProvider>();

    final success = await provider.createTransaccion(
      monto: double.parse(_montoController.text),
      descripcion: _descripcionController.text.trim(),
      tipo: _tipoSeleccionado,
      categoriaId: _categoriaSeleccionada!,
      fecha: _fechaSeleccionada,
    );

    if (success && mounted) {
      // Mostrar mensaje de éxito
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Text('${_tipoSeleccionado == 'ingreso' ? 'Ingreso' : 'Gasto'} guardado exitosamente'),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      // Limpiar formulario
      _limpiarFormulario();
    }
  }

  void _limpiarFormulario() {
    _montoController.clear();
    _descripcionController.clear();
    setState(() {
      _categoriaSeleccionada = null;
      _fechaSeleccionada = DateTime.now();
      _tipoSeleccionado = 'gasto'; // Resetear a gasto por defecto
    });
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help_outline, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Ayuda'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Selecciona si es un gasto o ingreso'),
            Text('• Ingresa el monto en bolivianos (BOB)'),
            Text('• Describe brevemente el movimiento'),
            Text('• Elige la categoría correspondiente'),
            Text('• Selecciona la fecha del movimiento'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];

    return '${date.day} de ${months[date.month - 1]} de ${date.year}';
  }

  @override
  void dispose() {
    _montoController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }
}