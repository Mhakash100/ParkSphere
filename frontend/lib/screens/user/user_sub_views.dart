import 'package:flutter/material.dart';
import '../../models/booking_model.dart';
import '../../models/company_model.dart';
import '../../models/parking_slot_model.dart';
import '../../models/payment_model.dart';
import '../../models/subscription_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/status_badge.dart';

class UserVehiclesAndSessionsTab extends StatefulWidget {
  final List<VehicleModel> vehicles;
  final List<BookingModel> bookings;
  final Map<int, ParkingSlotModel> slotById;
  final Map<int, CompanyModel> companyById;
  final VoidCallback onRefresh;
  final Future<void> Function(BookingModel) onCheckIn;
  final Future<void> Function(BookingModel) onCheckout;
  final Future<void> Function(BookingModel) onCancel;
  final Future<void> Function(BookingModel) onPay;

  const UserVehiclesAndSessionsTab({
    super.key,
    required this.vehicles,
    required this.bookings,
    required this.slotById,
    required this.companyById,
    required this.onRefresh,
    required this.onCheckIn,
    required this.onCheckout,
    required this.onCancel,
    required this.onPay,
  });

  @override
  State<UserVehiclesAndSessionsTab> createState() => _UserVehiclesAndSessionsTabState();
}

class _UserVehiclesAndSessionsTabState extends State<UserVehiclesAndSessionsTab> {
  Future<void> _showVehicleFormDialog([VehicleModel? existing]) async {
    final plateCtrl = TextEditingController(text: existing?.plateNumber ?? '');
    final modelCtrl = TextEditingController(text: existing?.model ?? '');
    final colorCtrl = TextEditingController(text: existing?.color ?? '');
    String vehicleType = existing?.vehicleType ?? 'CAR';
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Register New Vehicle' : 'Update Vehicle'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: plateCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Plate Number',
                    hintText: 'DHAKA-METRO-GA-11-2233',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: vehicleType,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(labelText: 'Vehicle Category'),
                  items: AppFormatters.vehicleTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setModalState(() => vehicleType = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Model / Make (Optional)',
                    hintText: 'e.g. Toyota Premio',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: colorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Color (Optional)',
                    hintText: 'e.g. Pearl White',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final plate = plateCtrl.text.trim().toUpperCase();
                      if (plate.isEmpty) return;
                      setModalState(() => saving = true);
                      try {
                        final body = {
                          'plateNumber': plate,
                          'vehicleType': vehicleType,
                          'model': modelCtrl.text.trim(),
                          'color': colorCtrl.text.trim(),
                        };
                        if (existing == null) {
                          await ApiService.post('/bookings/vehicles', body);
                        } else {
                          await ApiService.put('/bookings/vehicles/${existing.id}', body);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        widget.onRefresh();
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
                        if (ctx.mounted) setModalState(() => saving = false);
                      }
                    },
              child: Text(existing == null ? 'Add Vehicle' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteVehicle(VehicleModel v) async {
    try {
      final res = await ApiService.delete('/bookings/vehicles/${v.id}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Vehicle removed')),
        );
      }
      widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveSessions = widget.bookings.where((b) => b.isLive).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Active Entry & Exit Control',
            subtitle: 'Check in pre-booked vehicles, complete active parking exits, or cancel reservations.',
          ),
          const SizedBox(height: 14),
          if (liveSessions.isEmpty)
            const EmptyStateWidget(
              icon: Icons.directions_car_outlined,
              title: 'No Active or Pre-Booked Sessions',
              message: 'Select any available parking slot in the Parking Slots view to start an instant or scheduled session.',
            )
          else
            Column(
              children: liveSessions.map((b) {
                final slot = widget.slotById[b.slotId];
                final company = widget.companyById[b.companyId];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: b.status == 'OVERDUE'
                          ? AppColors.error.withValues(alpha: 0.45)
                          : AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(b.vehicleNumber, style: AppTypography.headlineMedium),
                                    const SizedBox(width: 10),
                                    StatusBadge(status: b.status),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${company?.name ?? 'Company #${b.companyId}'} • Slot ${slot?.slotNumber ?? '#${b.slotId}'} (${b.vehicleType})',
                                  style: AppTypography.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Current Bill', style: AppTypography.bodySmall),
                              Text(
                                AppFormatters.currency(b.finalAmount),
                                style: AppTypography.headlineMedium.copyWith(color: AppColors.secondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 22),
                      Wrap(
                        spacing: 24,
                        runSpacing: 8,
                        children: [
                          _MetaItem(label: 'Entry Time', value: AppFormatters.dateTime(b.entryTime)),
                          _MetaItem(label: 'Expected Exit', value: AppFormatters.dateTime(b.expectedExitTime)),
                          _MetaItem(
                            label: 'Duration',
                            value: AppFormatters.durationMinutes(b.actualDurationMinutes ?? b.expectedDurationMinutes),
                          ),
                          if ((b.overtimeMinutes ?? 0) > 0)
                            _MetaItem(
                              label: 'Overtime',
                              value: '${b.overtimeMinutes}m (+${AppFormatters.currency(b.overtimeCharge)})',
                              valueColor: AppColors.error,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (b.status == 'PRE_BOOKED')
                            ElevatedButton.icon(
                              onPressed: () => widget.onCheckIn(b),
                              icon: const Icon(Icons.login_rounded, size: 17),
                              label: const Text('Check In Vehicle'),
                            ),
                          if (b.status == 'ACTIVE' || b.status == 'OVERDUE')
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                              onPressed: () => widget.onCheckout(b),
                              icon: const Icon(Icons.logout_rounded, size: 17),
                              label: const Text('Exit & Checkout'),
                            ),
                          if (!b.isPaid)
                            OutlinedButton.icon(
                              onPressed: () => widget.onPay(b),
                              icon: const Icon(Icons.payment_rounded, size: 17, color: AppColors.secondary),
                              label: Text('Pay ${AppFormatters.currency(b.finalAmount)}'),
                            ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: BorderSide(color: AppColors.error.withValues(alpha: 0.45)),
                            ),
                            onPressed: () => widget.onCancel(b),
                            icon: const Icon(Icons.cancel_outlined, size: 17),
                            label: const Text('Cancel Session'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 28),
          SectionHeader(
            title: 'Registered Vehicles (${widget.vehicles.length})',
            subtitle: 'Manage your saved license plates for instant one-click parking.',
            trailing: ElevatedButton.icon(
              onPressed: () => _showVehicleFormDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Vehicle'),
            ),
          ),
          const SizedBox(height: 14),
          if (widget.vehicles.isEmpty)
            EmptyStateWidget(
              icon: Icons.garage_outlined,
              title: 'No Vehicles Registered',
              message: 'Add your car, motorcycle, SUV, or van plate number to streamline check-ins.',
              actionLabel: 'Register Vehicle',
              onAction: () => _showVehicleFormDialog(),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 900 ? 3 : (constraints.maxWidth >= 580 ? 2 : 1);
                const spacing = 14.0;
                final cardWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: widget.vehicles.map((v) {
                    return SizedBox(
                      width: cardWidth,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(Icons.directions_car_rounded, color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(v.plateNumber, style: AppTypography.titleMedium),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${v.vehicleType}${v.model.isNotEmpty ? ' • ${v.model}' : ''}${v.color.isNotEmpty ? ' (${v.color})' : ''}',
                                    style: AppTypography.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit Vehicle',
                              icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                              onPressed: () => _showVehicleFormDialog(v),
                            ),
                            IconButton(
                              tooltip: 'Remove Vehicle',
                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                              onPressed: () => _deleteVehicle(v),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}

class UserHistoryTab extends StatefulWidget {
  final List<BookingModel> bookings;
  final Map<int, ParkingSlotModel> slotById;
  final Map<int, CompanyModel> companyById;
  final Future<void> Function(BookingModel) onPay;
  final Future<void> Function(BookingModel) onRequestRefund;

  const UserHistoryTab({
    super.key,
    required this.bookings,
    required this.slotById,
    required this.companyById,
    required this.onPay,
    required this.onRequestRefund,
  });

  @override
  State<UserHistoryTab> createState() => _UserHistoryTabState();
}

class _UserHistoryTabState extends State<UserHistoryTab> {
  String _statusFilter = 'ALL';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.bookings.where((b) {
      if (_statusFilter != 'ALL' && b.status != _statusFilter) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final slotNum = widget.slotById[b.slotId]?.slotNumber.toLowerCase() ?? '';
        final compName = widget.companyById[b.companyId]?.name.toLowerCase() ?? '';
        return b.vehicleNumber.toLowerCase().contains(q) ||
            slotNum.contains(q) ||
            compName.contains(q) ||
            '#${b.id}'.contains(q);
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Parking Session History',
            subtitle: 'Complete audit log of past and active parking reservations, durations, and charges.',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search plate, slot, or facility...',
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                    isDense: true,
                  ),
                ),
              ),
              ...['ALL', 'ACTIVE', 'PRE_BOOKED', 'COMPLETED', 'OVERDUE', 'CANCELLED'].map((st) {
                return ChoiceChip(
                  label: Text(st.replaceAll('_', ' ')),
                  selected: _statusFilter == st,
                  onSelected: (_) => setState(() => _statusFilter = st),
                );
              }),
            ],
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.history_rounded,
              title: 'No Matching Parking Records',
              message: 'Adjust your search or status filter, or create a new parking reservation.',
            )
          else
            Column(
              children: filtered.map((b) {
                final slot = widget.slotById[b.slotId];
                final company = widget.companyById[b.companyId];
                final canRequestRefund = b.refundStatus == 'NONE' &&
                    (b.isPaid || b.status == 'COMPLETED' || b.status == 'PRE_BOOKED');

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('Booking #${b.id}', style: AppTypography.titleMedium),
                                Text('• ${b.vehicleNumber}', style: AppTypography.bodyMedium),
                                StatusBadge(status: b.status),
                                StatusBadge(status: b.paymentStatus),
                                if (b.refundStatus != 'NONE')
                                  StatusBadge(status: 'REFUND ${b.refundStatus}'),
                              ],
                            ),
                          ),
                          Text(
                            AppFormatters.currency(b.finalAmount),
                            style: AppTypography.headlineMedium.copyWith(color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${company?.name ?? 'Company #${b.companyId}'} • Slot ${slot?.slotNumber ?? '#${b.slotId}'} (${b.vehicleType}) • Rate: ${AppFormatters.currency(b.perMinuteRate)}/min',
                        style: AppTypography.bodySmall,
                      ),
                      const Divider(height: 20),
                      Wrap(
                        spacing: 24,
                        runSpacing: 8,
                        children: [
                          _MetaItem(label: 'Entry', value: AppFormatters.dateTime(b.entryTime)),
                          _MetaItem(
                            label: b.exitTime != null ? 'Actual Exit' : 'Expected Exit',
                            value: AppFormatters.dateTime(b.exitTime ?? b.expectedExitTime),
                          ),
                          _MetaItem(
                            label: 'Billed Duration',
                            value: AppFormatters.durationMinutes(
                              b.actualDurationMinutes ?? b.expectedDurationMinutes,
                            ),
                          ),
                          if (b.overtimeCharge > 0)
                            _MetaItem(
                              label: 'Overtime Fee',
                              value: AppFormatters.currency(b.overtimeCharge),
                              valueColor: AppColors.error,
                            ),
                          if (b.discountAmount > 0)
                            _MetaItem(
                              label: 'Member Discount',
                              value: '-${AppFormatters.currency(b.discountAmount)}',
                              valueColor: AppColors.success,
                            ),
                        ],
                      ),
                      if (!b.isPaid || canRequestRefund) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            if (!b.isPaid && b.status != 'CANCELLED')
                              ElevatedButton.icon(
                                onPressed: () => widget.onPay(b),
                                icon: const Icon(Icons.payment_rounded, size: 16),
                                label: const Text('Settle Payment'),
                              ),
                            if (canRequestRefund)
                              OutlinedButton.icon(
                                onPressed: () => widget.onRequestRefund(b),
                                icon: const Icon(Icons.assignment_return_outlined, size: 16),
                                label: const Text('Request Refund'),
                              ),
                          ],
                        ),
                      ],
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

class UserSubscriptionsTab extends StatelessWidget {
  final List<UserSubscriptionModel> subscriptions;
  final List<MembershipPlanModel> plans;
  final Map<int, CompanyModel> companyById;
  final Future<void> Function(MembershipPlanModel) onSubscribe;

  const UserSubscriptionsTab({
    super.key,
    required this.subscriptions,
    required this.plans,
    required this.companyById,
    required this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final activeSubs = subscriptions.where((s) => s.isActive).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Active Memberships',
            subtitle: 'Active passes automatically apply per-minute parking discounts at participating companies.',
          ),
          const SizedBox(height: 14),
          if (activeSubs.isEmpty)
            const EmptyStateWidget(
              icon: Icons.card_membership_outlined,
              title: 'No Active Membership Pass',
              message: 'Choose a monthly or enterprise parking plan below to unlock automatic rate discounts.',
            )
          else
            Column(
              children: activeSubs.map((sub) {
                final comp = companyById[sub.companyId];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.workspace_premium_rounded, color: AppColors.success),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(sub.planName, style: AppTypography.headlineMedium),
                                const SizedBox(width: 10),
                                StatusBadge(status: sub.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${comp?.name ?? 'Facility #${sub.companyId}'} • ${sub.discountPercent.toStringAsFixed(0)}% Automatic Discount • Valid until ${AppFormatters.dateTime(sub.endDate)}',
                              style: AppTypography.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 28),
          const SectionHeader(
            title: 'Available Parking Membership Plans',
            subtitle: 'Compare operator plans and subscribe with instant digital payment.',
          ),
          const SizedBox(height: 14),
          if (plans.isEmpty)
            const EmptyStateWidget(
              icon: Icons.layers_clear_outlined,
              title: 'No Membership Plans Published',
              message: 'Parking operators have not published subscription tiers yet.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 960 ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
                const spacing = 16.0;
                final width = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: plans.map((plan) {
                    final comp = companyById[plan.companyId];
                    final alreadyActive = activeSubs.any((s) => s.planId == plan.id);
                    return SizedBox(
                      width: width,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: alreadyActive ? AppColors.success.withValues(alpha: 0.45) : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(plan.name, style: AppTypography.headlineMedium),
                                ),
                                StatusBadge(status: '${plan.discountPercent.toStringAsFixed(0)}% OFF'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              comp?.name ?? 'Company #${plan.companyId}',
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  AppFormatters.currency(plan.price, decimals: 0),
                                  style: AppTypography.displayLarge.copyWith(color: AppColors.primary),
                                ),
                                Text(
                                  ' / ${plan.durationDays} days',
                                  style: AppTypography.bodyMedium,
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            ...plan.benefits.map(
                              (b) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(b, style: AppTypography.bodyMedium)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => onSubscribe(plan),
                                child: Text(alreadyActive ? 'Extend Membership' : 'Subscribe Now'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}

class UserPaymentsTab extends StatelessWidget {
  final List<BookingModel> bookings;
  final List<PaymentTransactionModel> payments;
  final Future<void> Function(BookingModel) onPay;

  const UserPaymentsTab({
    super.key,
    required this.bookings,
    required this.payments,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final pendingBookings = bookings
        .where((b) => !b.isPaid && b.status != 'CANCELLED' && b.finalAmount > 0)
        .toList();
    final totalPaid = payments
        .where((p) => p.status == 'VERIFIED')
        .fold<double>(0.0, (sum, p) => sum + p.finalAmount);
    final totalSaved = payments.fold<double>(0.0, (sum, p) => sum + p.discountAmount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 780 ? 3 : 1;
              const spacing = 14.0;
              final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Total Settled Payments',
                      value: AppFormatters.currency(totalPaid),
                      icon: Icons.verified_rounded,
                      accentColor: AppColors.success,
                      subtitle: '${payments.length} ledger entries',
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Pending Dues',
                      value: AppFormatters.currency(
                        pendingBookings.fold<double>(0.0, (s, b) => s + b.finalAmount),
                      ),
                      icon: Icons.pending_actions_rounded,
                      accentColor: AppColors.warning,
                      subtitle: '${pendingBookings.length} unpaid sessions',
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Membership Savings',
                      value: AppFormatters.currency(totalSaved),
                      icon: Icons.savings_outlined,
                      accentColor: AppColors.secondary,
                      subtitle: 'Lifetime subscriber discount',
                    ),
                  ),
                ],
              );
            },
          ),
          if (pendingBookings.isNotEmpty) ...[
            const SizedBox(height: 24),
            const SectionHeader(
              title: 'Pending Invoices',
              subtitle: 'Complete digital payment for active or completed parking sessions.',
            ),
            const SizedBox(height: 12),
            ...pendingBookings.map((b) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Booking #${b.id} • ${b.vehicleNumber}', style: AppTypography.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              'Status: ${b.status} • Duration: ${AppFormatters.durationMinutes(b.actualDurationMinutes ?? b.expectedDurationMinutes)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.currency(b.finalAmount),
                        style: AppTypography.headlineMedium.copyWith(color: AppColors.warning),
                      ),
                      const SizedBox(width: 14),
                      ElevatedButton(
                        onPressed: () => onPay(b),
                        child: const Text('Pay Now'),
                      ),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 24),
          const SectionHeader(
            title: 'Payment Transactions Ledger',
            subtitle: 'Verified digital payment receipts and refund records.',
          ),
          const SizedBox(height: 12),
          if (payments.isEmpty)
            const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Payment Transactions Yet',
              message: 'Once you settle a parking session or subscribe to a plan, your digital receipt appears here.',
            )
          else
            Column(
              children: payments.map((tx) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: (tx.status == 'REFUNDED' ? AppColors.secondary : AppColors.success)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          tx.status == 'REFUNDED' ? Icons.replay_rounded : Icons.receipt_rounded,
                          color: tx.status == 'REFUNDED' ? AppColors.secondary : AppColors.success,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(tx.transactionId, style: AppTypography.titleMedium),
                                const SizedBox(width: 8),
                                StatusBadge(status: tx.paymentType),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Method: ${tx.paymentMethod} • ${AppFormatters.dateTime(tx.paidAt)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.currency(tx.finalAmount),
                            style: AppTypography.titleMedium.copyWith(
                              color: tx.finalAmount < 0 ? AppColors.secondary : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge(status: tx.status),
                        ],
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

class _MetaItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetaItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(
            color: valueColor ?? AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
