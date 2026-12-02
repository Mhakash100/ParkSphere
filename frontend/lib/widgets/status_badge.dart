import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.status,
    this.icon,
  });

  Color get _color {
    switch (status.toUpperCase()) {
      case 'AVAILABLE':
      case 'APPROVED':
      case 'VERIFIED':
      case 'PAID':
      case 'COMPLETED':
        return AppColors.success;
      case 'ACTIVE':
        return AppColors.primary;
      case 'RESERVED':
      case 'PRE_BOOKED':
      case 'PENDING':
      case 'REQUESTED':
        return AppColors.warning;
      case 'OCCUPIED':
      case 'OVERDUE':
      case 'REJECTED':
      case 'CANCELLED':
      case 'NO_SHOW':
      case 'UNAVAILABLE':
        return AppColors.error;
      case 'REFUNDED':
        return AppColors.secondary;
      case 'REMOVED':
        return AppColors.textMuted;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: c),
            const SizedBox(width: 5),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            status.replaceAll('_', ' '),
            style: AppTypography.labelBadge.copyWith(color: c),
          ),
        ],
      ),
    );
  }
}
