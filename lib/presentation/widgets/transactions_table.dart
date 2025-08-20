import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_constants.dart';

class TransactionsTable extends StatelessWidget {
  final List<RecordModel> transacciones;

  const TransactionsTable({
    super.key,
    required this.transacciones,
  });

  @override
  Widget build(BuildContext context) {
    if (transacciones.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppConstants.spacingLarge),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.onSurfaceVariant.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: AppColors.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: AppConstants.spacing),
            Text(
              'No hay movimientos hoy',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSmall),
            Text(
              '¡Registra tu primer movimiento del día!',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.onSurfaceVariant.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.onSurfaceVariant.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Header de la tabla
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacing,
              vertical: AppConstants.spacing,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Descripción',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    'Monto',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    'Tipo',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          // Filas de datos
          ...transacciones.take(5).map((transaccion) {
            final monto = (transaccion.data['monto'] as num).toDouble();
            final descripcion = transaccion.data['descripcion'] as String;
            final tipo = transaccion.data['tipo'] as String;

            // Cambiar el acceso a la categoría expandida
            final categoria = transaccion.expand['categoria_id']?.isNotEmpty == true
                ? transaccion.expand['categoria_id']?.first
                : null;
            final categoriaNombre = categoria?.data['nombre'] as String? ?? 'Sin categoría';
            final categoriaColor = categoria?.data['color'] != null
                ? Color(int.parse((categoria!.data['color'] as String).replaceAll('#', '0xFF')))
                : Colors.grey;

            final isIngreso = tipo == 'ingreso';

            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacing,
                vertical: AppConstants.spacing,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.onSurfaceVariant.withOpacity(0.1),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  // Descripción y categoría
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          descripcion,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: categoriaColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                categoriaNombre,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Monto
                  Expanded(
                    flex: 1,
                    child: Text(
                      '${isIngreso ? '+' : '-'}\$${monto.toStringAsFixed(0)}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isIngreso ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  // Tipo
                  Expanded(
                    flex: 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isIngreso
                            ? AppColors.success.withOpacity(0.1)
                            : AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isIngreso ? 'Ingreso' : 'Gasto',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isIngreso ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}