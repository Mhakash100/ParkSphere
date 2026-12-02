import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/constants.dart';

class OccupancyDonutChart extends StatelessWidget {
  final int available;
  final int occupied;
  final int reserved;

  const OccupancyDonutChart({
    super.key,
    required this.available,
    required this.occupied,
    required this.reserved,
  });

  @override
  Widget build(BuildContext context) {
    final total = available + occupied + reserved;
    final activeUsed = occupied + reserved;
    final utilizationPct = total > 0 ? ((activeUsed / total) * 100).round() : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Live Space Utilization', style: AppTypography.titleMedium),
          const SizedBox(height: 4),
          Text('Real-time slot capacity distribution ($total total)', style: AppTypography.bodySmall),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(
                  painter: _DonutPainter(
                    available: available,
                    occupied: occupied,
                    reserved: reserved,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$utilizationPct%',
                          style: AppTypography.headlineLarge.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Text('In Use', style: AppTypography.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LegendItem(color: AppColors.success, label: 'Available', count: available, total: total),
                    const SizedBox(height: 12),
                    _LegendItem(color: AppColors.error, label: 'Occupied', count: occupied, total: total),
                    const SizedBox(height: 12),
                    _LegendItem(color: AppColors.warning, label: 'Reserved', count: reserved, total: total),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int count;
  final int total;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (count / total * 100).toStringAsFixed(0) : '0';
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AppTypography.bodyMedium)),
        Text(
          '$count ($pct%)',
          style: AppTypography.titleMedium.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final int available;
  final int occupied;
  final int reserved;

  _DonutPainter({
    required this.available,
    required this.occupied,
    required this.reserved,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = available + occupied + reserved;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 16.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = AppColors.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0) return;

    final segments = [
      (available, AppColors.success),
      (occupied, AppColors.error),
      (reserved, AppColors.warning),
    ];

    double startAngle = -math.pi / 2;
    for (final seg in segments) {
      if (seg.$1 <= 0) continue;
      final sweep = (seg.$1 / total) * 2 * math.pi;
      final paint = Paint()
        ..color = seg.$2
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.available != available ||
      oldDelegate.occupied != occupied ||
      oldDelegate.reserved != reserved;
}

class RevenueBarChart extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<ChartBarItem> items;

  const RevenueBarChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = items.fold<double>(0.0, (prev, e) => e.value > prev ? e.value : prev);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, style: AppTypography.bodySmall),
          const SizedBox(height: 20),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('No verified revenue data recorded yet.', style: AppTypography.bodyMedium),
              ),
            )
          else
            Column(
              children: items.map((item) {
                final ratio = maxVal > 0 ? (item.value / maxVal).clamp(0.0, 1.0) : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              item.label,
                              style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            item.formattedValue ?? AppFormatters.currency(item.value),
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 13.5,
                              color: item.color,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          backgroundColor: AppColors.background,
                          valueColor: AlwaysStoppedAnimation<Color>(item.color),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class ChartBarItem {
  final String label;
  final double value;
  final Color color;
  final String? formattedValue;

  const ChartBarItem({
    required this.label,
    required this.value,
    this.color = AppColors.primary,
    this.formattedValue,
  });
}
