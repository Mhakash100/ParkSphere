import 'package:flutter/material.dart';
import '../../models/company_model.dart';
import '../../models/parking_slot_model.dart';
import '../../models/subscription_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/constants.dart';

class CreateBookingDialog extends StatefulWidget {
  final ParkingSlotModel slot;
  final CompanyModel? company;
  final List<VehicleModel> vehicles;
  final List<UserSubscriptionModel> subscriptions;
  final VoidCallback onSuccess;

  const CreateBookingDialog({
    super.key,
    required this.slot,
    this.company,
    required this.vehicles,
    required this.subscriptions,
    required this.onSuccess,
  });

  @override
  State<CreateBookingDialog> createState() => _CreateBookingDialogState();
}

class _CreateBookingDialogState extends State<CreateBookingDialog> {
  String _bookingType = 'INSTANT';
  String? _selectedVehicleNumber;
  final _manualPlateCtrl = TextEditingController();
  bool _useNewVehicle = false;
  int _durationMinutes = 60;
  DateTime _scheduledDateTime = DateTime.now().add(const Duration(minutes: 30));
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final matching = widget.vehicles
        .where((v) => v.vehicleType.toUpperCase() == widget.slot.vehicleType.toUpperCase())
        .toList();
    if (matching.isNotEmpty) {
      _selectedVehicleNumber = matching.first.plateNumber;
      _useNewVehicle = false;
    } else {
      _useNewVehicle = true;
    }
  }

  @override
  void dispose() {
    _manualPlateCtrl.dispose();
    super.dispose();
  }

  double get _activeDiscountPercent {
    final activeSubs = widget.subscriptions
        .where((s) => s.isActive && s.companyId == widget.slot.companyId)
        .toList();
    if (activeSubs.isEmpty) return 0.0;
    return activeSubs.first.discountPercent;
  }

  double get _baseAmount => widget.slot.perMinuteRate * _durationMinutes;
  double get _discountAmount => _baseAmount * (_activeDiscountPercent / 100.0);
  double get _estimatedTotal => _baseAmount - _discountAmount;

  String _formatIsoLocalDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)}T${two(dt.hour)}:${two(dt.minute)}:00';
  }

  Future<void> _pickScheduleTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledDateTime),
    );
    if (time == null) return;
    setState(() {
      _scheduledDateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _submit() async {
    final plate = _useNewVehicle
        ? _manualPlateCtrl.text.trim().toUpperCase()
        : (_selectedVehicleNumber ?? '').trim().toUpperCase();

    if (plate.isEmpty) {
      setState(() => _error = 'Please select or enter a vehicle plate number.');
      return;
    }
    if (_durationMinutes < 15) {
      setState(() => _error = 'Minimum booking duration is 15 minutes.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      // Save new vehicle to user's fleet if requested and not already saved
      if (_useNewVehicle &&
          !widget.vehicles.any((v) => v.plateNumber.toUpperCase() == plate)) {
        try {
          await ApiService.post('/bookings/vehicles', {
            'plateNumber': plate,
            'vehicleType': widget.slot.vehicleType,
            'model': '',
            'color': '',
          });
        } catch (_) {
          // Proceed even if vehicle already exists on account
        }
      }

      final payload = <String, dynamic>{
        'slotId': widget.slot.id,
        'companyId': widget.slot.companyId,
        'bookingType': _bookingType,
        'vehicleNumber': plate,
        'vehicleType': widget.slot.vehicleType,
        'expectedDurationMinutes': _durationMinutes,
      };
      if (_bookingType == 'PRE_BOOKING') {
        payload['scheduledEntryTime'] = _formatIsoLocalDateTime(_scheduledDateTime);
      }

      final res = await ApiService.post('/bookings/create', payload);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Booking confirmed!'),
            backgroundColor: AppColors.success,
          ),
        );
        widget.onSuccess();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchingVehicles = widget.vehicles
        .where((v) => v.vehicleType.toUpperCase() == widget.slot.vehicleType.toUpperCase())
        .toList();

    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.local_parking_rounded, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reserve Slot ${widget.slot.slotNumber}', style: AppTypography.headlineMedium),
                Text(
                  '${widget.company?.name ?? 'Facility #${widget.slot.companyId}'} • ${widget.slot.vehicleType}',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
                  ),
                  child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 12.5)),
                ),
                const SizedBox(height: 14),
              ],
              const Text('Booking Mode', style: AppTypography.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'INSTANT',
                    icon: Icon(Icons.flash_on_rounded, size: 17),
                    label: Text('Park Now (Instant)'),
                  ),
                  ButtonSegment(
                    value: 'PRE_BOOKING',
                    icon: Icon(Icons.schedule_rounded, size: 17),
                    label: Text('Pre-Book Slot'),
                  ),
                ],
                selected: {_bookingType},
                onSelectionChanged: (set) => setState(() => _bookingType = set.first),
              ),
              if (_bookingType == 'PRE_BOOKING') ...[
                const SizedBox(height: 14),
                InkWell(
                  onTap: _pickScheduleTime,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_available_rounded, size: 18, color: AppColors.secondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Scheduled Arrival', style: AppTypography.bodySmall),
                              Text(
                                AppFormatters.dateTime(_formatIsoLocalDateTime(_scheduledDateTime)),
                                style: AppTypography.titleMedium.copyWith(fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                        const Text('Change', style: TextStyle(color: AppColors.primary, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Vehicle (${widget.slot.vehicleType})', style: AppTypography.titleMedium),
                  if (matchingVehicles.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _useNewVehicle = !_useNewVehicle),
                      child: Text(_useNewVehicle ? 'Choose Saved Vehicle' : '+ Enter New Plate'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (!_useNewVehicle && matchingVehicles.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _selectedVehicleNumber,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(
                    labelText: 'Select Registered Vehicle',
                    prefixIcon: Icon(Icons.directions_car_outlined, size: 20),
                  ),
                  items: matchingVehicles
                      .map(
                        (v) => DropdownMenuItem(
                          value: v.plateNumber,
                          child: Text(
                            '${v.plateNumber}${v.model.isNotEmpty ? ' (${v.model})' : ''}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedVehicleNumber = val),
                )
              else
                TextField(
                  controller: _manualPlateCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'License Plate Number (${widget.slot.vehicleType})',
                    hintText: 'e.g. DHAKA-METRO-GA-12-3456',
                    prefixIcon: const Icon(Icons.pin_outlined, size: 20),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Expected Duration', style: AppTypography.titleMedium),
                  Text(
                    AppFormatters.durationMinutes(_durationMinutes),
                    style: AppTypography.titleMedium.copyWith(color: AppColors.secondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [30, 60, 120, 180, 360].map((mins) {
                  final selected = _durationMinutes == mins;
                  return ChoiceChip(
                    label: Text(AppFormatters.durationMinutes(mins)),
                    selected: selected,
                    onSelected: (_) => setState(() => _durationMinutes = mins),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    _FeeLine(
                      label: 'Per-Minute Tariff',
                      value: '${AppFormatters.currency(widget.slot.perMinuteRate)}/min × $_durationMinutes min',
                    ),
                    const SizedBox(height: 6),
                    _FeeLine(label: 'Base Subtotal', value: AppFormatters.currency(_baseAmount)),
                    if (_activeDiscountPercent > 0) ...[
                      const SizedBox(height: 6),
                      _FeeLine(
                        label: 'Membership Discount (${_activeDiscountPercent.toStringAsFixed(0)}%)',
                        value: '- ${AppFormatters.currency(_discountAmount)}',
                        valueColor: AppColors.success,
                      ),
                    ],
                    const Divider(height: 18),
                    _FeeLine(
                      label: 'Estimated Total',
                      value: AppFormatters.currency(_estimatedTotal),
                      isBold: true,
                      valueColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _submitting ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_outline_rounded, size: 18),
          label: Text(_bookingType == 'PRE_BOOKING' ? 'Confirm Pre-Booking' : 'Start Parking'),
        ),
      ],
    );
  }
}

class _FeeLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _FeeLine({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: isBold ? AppTypography.titleMedium : AppTypography.bodyMedium),
        Text(
          value,
          style: (isBold ? AppTypography.titleMedium : AppTypography.bodyMedium).copyWith(
            color: valueColor ?? AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
