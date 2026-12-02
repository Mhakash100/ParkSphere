import 'package:flutter/material.dart';
import '../models/parking_slot_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/constants.dart';
import 'status_badge.dart';

class ParkingSlotCard extends StatelessWidget {
  final ParkingSlotModel slot;
  final String? companyName;
  final bool showVehicleDetails;
  final String? actionLabel;
  final VoidCallback? onAction;

  const ParkingSlotCard({
    super.key,
    required this.slot,
    this.companyName,
    this.showVehicleDetails = false,
    this.actionLabel,
    this.onAction,
  });

  IconData _vehicleIcon(String type) {
    switch (type.toUpperCase()) {
      case 'MOTORCYCLE':
        return Icons.two_wheeler_rounded;
      case 'SUV':
        return Icons.directions_car_filled_rounded;
      case 'VAN':
        return Icons.airport_shuttle_rounded;
      case 'OTHER':
        return Icons.local_shipping_rounded;
      default:
        return Icons.directions_car_rounded;
    }
  }

  Color get _stateColor {
    if (slot.isAvailable) return AppColors.success;
    if (slot.isReserved) return AppColors.warning;
    if (slot.isOccupied) return AppColors.error;
    return AppColors.textMuted;
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = slot.isAvailable
        ? AppColors.success.withValues(alpha: 0.35)
        : slot.isReserved
            ? AppColors.warning.withValues(alpha: 0.35)
            : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _stateColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(_vehicleIcon(slot.vehicleType), color: _stateColor, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(slot.slotNumber, style: AppTypography.titleMedium),
                      Text('${slot.vehicleType} • ${slot.floor}', style: AppTypography.bodySmall),
                    ],
                  ),
                ],
              ),
              StatusBadge(status: slot.status),
            ],
          ),
          const SizedBox(height: 12),
          if (companyName != null && companyName!.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.business_outlined, size: 13, color: AppColors.textMuted),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    companyName!,
                    style: AppTypography.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tariff Rate', style: AppTypography.bodySmall),
                    Text(
                      '${AppFormatters.currency(slot.perMinuteRate)}/min',
                      style: AppTypography.titleMedium.copyWith(color: AppColors.secondary),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Hourly Eq.', style: AppTypography.bodySmall),
                    Text(
                      '${AppFormatters.currency(slot.hourlyRate)}/hr',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (showVehicleDetails && slot.currentVehicleNumber != null && slot.currentVehicleNumber!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.pin_outlined, size: 14, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Vehicle: ${slot.currentVehicleNumber}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (slot.expectedExitTime != null)
                    Text(
                      'Until ${AppFormatters.shortTime(slot.expectedExitTime)}',
                      style: AppTypography.bodySmall,
                    ),
                ],
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: slot.isAvailable ? AppColors.primary : AppColors.surfaceElevated,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text(actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
