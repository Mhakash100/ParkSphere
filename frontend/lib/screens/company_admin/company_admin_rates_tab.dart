import 'package:flutter/material.dart';
import '../../models/parking_slot_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';

class CompanyAdminRatesTab extends StatefulWidget {
  final List<ParkingSlotModel> slots;
  final VoidCallback onUpdated;

  const CompanyAdminRatesTab({
    super.key,
    required this.slots,
    required this.onUpdated,
  });

  @override
  State<CompanyAdminRatesTab> createState() => _CompanyAdminRatesTabState();
}

class _CompanyAdminRatesTabState extends State<CompanyAdminRatesTab> {
  String _targetMode = 'VEHICLE_TYPE'; // VEHICLE_TYPE or SLOT
  String _selectedVehicleType = 'CAR';
  int? _selectedSlotId;
  final _rateCtrl = TextEditingController();
  final _overtimeCtrl = TextEditingController(text: '1.5');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _syncDefaultRateFromSlots();
  }

  @override
  void didUpdateWidget(covariant CompanyAdminRatesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slots != widget.slots) {
      _syncDefaultRateFromSlots();
    }
  }

  void _syncDefaultRateFromSlots() {
    if (_targetMode == 'VEHICLE_TYPE') {
      final matching = widget.slots
          .where((s) => s.vehicleType.toUpperCase() == _selectedVehicleType)
          .toList();
      if (matching.isNotEmpty) {
        _rateCtrl.text = matching.first.perMinuteRate.toStringAsFixed(2);
        _overtimeCtrl.text = matching.first.overtimeMultiplier.toStringAsFixed(2);
      }
    } else if (_selectedSlotId != null) {
      final found = widget.slots.where((s) => s.id == _selectedSlotId).toList();
      if (found.isNotEmpty) {
        _rateCtrl.text = found.first.perMinuteRate.toStringAsFixed(2);
        _overtimeCtrl.text = found.first.overtimeMultiplier.toStringAsFixed(2);
      }
    }
  }

  @override
  void dispose() {
    _rateCtrl.dispose();
    _overtimeCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveRates() async {
    final parsedRate = double.tryParse(_rateCtrl.text.trim());
    final parsedMult = double.tryParse(_overtimeCtrl.text.trim()) ?? 1.5;

    if (parsedRate == null || parsedRate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid positive per-minute tariff rate in ৳.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (parsedMult < 1.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Overtime multiplier must be at least 1.0x.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_targetMode == 'SLOT' && _selectedSlotId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a specific parking slot to update.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Backend CompanyAdminController expects perMinuteRate as a String for BigDecimal parsing
      final payload = <String, dynamic>{
        'perMinuteRate': parsedRate.toStringAsFixed(2),
        'overtimeMultiplier': parsedMult,
      };
      if (_targetMode == 'SLOT') {
        payload['slotId'] = _selectedSlotId;
      } else {
        payload['vehicleType'] = _selectedVehicleType;
      }

      final res = await ApiService.put('/company-admin/pricing', payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Parking tariff updated successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      widget.onUpdated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Group slots by vehicleType to display current category tariff table
    final Map<String, List<ParkingSlotModel>> groupedByType = {};
    for (final vt in AppFormatters.vehicleTypes) {
      groupedByType[vt] = widget.slots.where((s) => s.vehicleType == vt).toList();
    }

    final previewPerMin = double.tryParse(_rateCtrl.text.trim()) ?? 0.0;
    final previewHourly = previewPerMin * 60;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Parking Rate & Tariff Configuration',
            subtitle: 'Configure per-minute parking tariffs (৳/min) and overtime multipliers across vehicle categories or individual bays.',
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 980;
              final editorCard = Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Update Tariff Schedule', style: AppTypography.headlineMedium),
                    const SizedBox(height: 4),
                    const Text(
                      'Changes apply immediately to newly created bookings and live slot cards.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 18),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'VEHICLE_TYPE',
                          icon: Icon(Icons.category_outlined, size: 17),
                          label: Text('By Vehicle Category'),
                        ),
                        ButtonSegment(
                          value: 'SLOT',
                          icon: Icon(Icons.pin_drop_outlined, size: 17),
                          label: Text('Specific Slot Override'),
                        ),
                      ],
                      selected: {_targetMode},
                      onSelectionChanged: (s) {
                        setState(() {
                          _targetMode = s.first;
                          if (_targetMode == 'SLOT' && _selectedSlotId == null && widget.slots.isNotEmpty) {
                            _selectedSlotId = widget.slots.first.id;
                          }
                          _syncDefaultRateFromSlots();
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_targetMode == 'VEHICLE_TYPE')
                      DropdownButtonFormField<String>(
                        initialValue: _selectedVehicleType,
                        dropdownColor: AppColors.surfaceElevated,
                        decoration: const InputDecoration(
                          labelText: 'Vehicle Category',
                          prefixIcon: Icon(Icons.directions_car_outlined, size: 20),
                        ),
                        items: AppFormatters.vehicleTypes
                            .map(
                              (vt) => DropdownMenuItem(
                                value: vt,
                                child: Text('$vt (${groupedByType[vt]?.length ?? 0} slots)'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setState(() {
                            _selectedVehicleType = v!;
                            _syncDefaultRateFromSlots();
                          });
                        },
                      )
                    else
                      DropdownButtonFormField<int>(
                        initialValue: _selectedSlotId,
                        dropdownColor: AppColors.surfaceElevated,
                        decoration: const InputDecoration(
                          labelText: 'Target Parking Slot',
                          prefixIcon: Icon(Icons.local_parking_rounded, size: 20),
                        ),
                        items: widget.slots
                            .map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text('${s.slotNumber} • ${s.vehicleType} (${s.floor})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setState(() {
                            _selectedSlotId = v;
                            _syncDefaultRateFromSlots();
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _rateCtrl,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Per-Minute Rate (৳/min)',
                              hintText: '2.50',
                              prefixIcon: Icon(Icons.payments_outlined, size: 20),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _overtimeCtrl,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Overtime Multiplier (x)',
                              hintText: '1.50',
                              prefixIcon: Icon(Icons.speed_rounded, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Derived Hourly Equivalent', style: AppTypography.bodySmall),
                              Text(
                                '${AppFormatters.currency(previewHourly)} / hour',
                                style: AppTypography.titleMedium.copyWith(color: AppColors.secondary),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Overtime Rate', style: AppTypography.bodySmall),
                              Text(
                                '${AppFormatters.currency(previewPerMin * (double.tryParse(_overtimeCtrl.text) ?? 1.5))}/min',
                                style: AppTypography.titleMedium.copyWith(color: AppColors.warning),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _saveRates,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_outlined, size: 19),
                        label: const Text('Apply Tariff Update'),
                      ),
                    ),
                  ],
                ),
              );

              final summaryCard = Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Active Category Tariff Matrix', style: AppTypography.headlineMedium),
                    const SizedBox(height: 4),
                    const Text(
                      'Live per-minute and hourly rates configured across your company slots.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    ...AppFormatters.vehicleTypes.map((vt) {
                      final list = groupedByType[vt] ?? [];
                      final sample = list.isNotEmpty ? list.first : null;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(vt, style: AppTypography.titleMedium),
                                      const SizedBox(width: 8),
                                      StatusBadge(status: '${list.length} SLOTS'),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    sample != null
                                        ? 'Hourly: ${AppFormatters.currency(sample.hourlyRate)} • Overtime: ${sample.overtimeMultiplier.toStringAsFixed(1)}x'
                                        : 'No slots configured for this category yet',
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              sample != null ? '${AppFormatters.currency(sample.perMinuteRate)}/min' : '—',
                              style: AppTypography.headlineMedium.copyWith(
                                color: sample != null ? AppColors.secondary : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: editorCard),
                    const SizedBox(width: 20),
                    Expanded(flex: 6, child: summaryCard),
                  ],
                );
              }
              return Column(
                children: [
                  editorCard,
                  const SizedBox(height: 20),
                  summaryCard,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
