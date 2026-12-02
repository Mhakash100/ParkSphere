
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/booking_model.dart';
import '../../models/company_model.dart';
import '../../models/parking_slot_model.dart';
import '../../models/payment_model.dart';
import '../../models/subscription_model.dart';
import '../../models/vehicle_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/parking_slot_card.dart';
import '../../widgets/saas_charts.dart';
import '../../widgets/saas_shell.dart';
import '../../widgets/status_badge.dart';
import '../shared/profile_settings_screen.dart';
import 'user_booking_dialog.dart';
import 'user_sub_views.dart';

class UserDashboard extends StatefulWidget {
  final bool embedded;

  const UserDashboard({super.key, this.embedded = false});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  int _navIndex = 0;
  bool _loading = true;
  String? _error;

  List<CompanyModel> _companies = [];
  List<ParkingSlotModel> _slots = [];
  List<VehicleModel> _vehicles = [];
  List<BookingModel> _bookings = [];
  List<UserSubscriptionModel> _subscriptions = [];
  List<MembershipPlanModel> _plans = [];
  List<PaymentTransactionModel> _payments = [];
  List<ParkingSlotModel> _recommendedSlots = [];
  List<BookingModel> _overdueBookings = [];

  int? _selectedCompanyId;
  String _selectedVehicleType = 'ALL';
  String _selectedSlotStatus = 'AVAILABLE';
  bool _loadingRecommendations = false;
  bool _loadingOverdue = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiService.get('/bookings/customer-data');

      if (!mounted) return;

      final rawCompanies = (res['companies'] as List?) ?? [];
      final rawSlots = (res['slots'] as List?) ?? [];
      final rawVehicles = (res['vehicles'] as List?) ?? [];
      final rawBookings = (res['bookings'] as List?) ?? [];
      final rawSubs = (res['subscriptions'] as List?) ?? [];
      final rawPlans = (res['plans'] as List?) ?? [];
      final rawPayments = (res['payments'] as List?) ?? [];

      setState(() {
        _companies = rawCompanies
            .map((e) => CompanyModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _slots = rawSlots
            .map((e) => ParkingSlotModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _vehicles = rawVehicles
            .map((e) => VehicleModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _bookings = rawBookings
            .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _subscriptions = rawSubs
            .map((e) => UserSubscriptionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _plans = rawPlans
            .map((e) => MembershipPlanModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _payments = rawPayments
            .map((e) => PaymentTransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<int, CompanyModel> get _companyById =>
      {for (final c in _companies) c.id: c};

  Map<int, ParkingSlotModel> get _slotById =>
      {for (final s in _slots) s.id: s};

  void _openBookingDialog(ParkingSlotModel slot) {
    showDialog(
      context: context,
      builder: (_) => CreateBookingDialog(
        slot: slot,
        company: _companyById[slot.companyId],
        vehicles: _vehicles,
        subscriptions: _subscriptions,
        onSuccess: _loadData,
      ),
    );
  }

  Future<void> _checkInBooking(BookingModel b) async {
    try {
      final res = await ApiService.put('/bookings/${b.id}/check-in');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Checked in!'),
            backgroundColor: AppColors.success,
          ),
        );
      }

      await _loadData();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _checkoutBooking(BookingModel b) async {
    try {
      final res = await ApiService.put('/bookings/${b.id}/checkout');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Checked out successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }

      await _loadData();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _cancelBooking(BookingModel b) async {
    try {
      final res = await ApiService.delete('/bookings/${b.id}/cancel');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Booking cancelled'),
          ),
        );
      }

      await _loadData();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _payBooking(BookingModel b) async {
    String selectedMethod = AppFormatters.paymentMethods.first;
    bool paying = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Pay Booking #${b.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vehicle: ${b.vehicleNumber}', style: AppTypography.bodyMedium),
              const SizedBox(height: 8),
              Text(
                'Amount Due: ${AppFormatters.currency(b.finalAmount)}',
                style: AppTypography.headlineLarge.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedMethod,
                dropdownColor: AppColors.surfaceElevated,
                decoration: const InputDecoration(
                  labelText: 'Payment Gateway / Method',
                ),
                items: AppFormatters.paymentMethods
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setModalState(() => selectedMethod = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: paying ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: paying
                  ? null
                  : () async {
                      setModalState(() => paying = true);

                      try {
                        final res = await ApiService.post(
                          '/bookings/${b.id}/pay',
                          {'paymentMethod': selectedMethod},
                        );

                        if (ctx.mounted) Navigator.pop(ctx);

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res['message']?.toString() ?? 'Payment verified!',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }

                        await _loadData();
                      } catch (e) {
                        _showError(e);
                      } finally {
                        if (ctx.mounted) {
                          setModalState(() => paying = false);
                        }
                      }
                    },
              child: const Text('Confirm Payment'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestRefund(BookingModel b) async {
    final reasonCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Request Refund • Booking #${b.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Refund Amount: ${AppFormatters.currency(b.finalAmount)}',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason for Refund',
                  hintText: 'Describe why you are requesting a refund...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      setModalState(() => submitting = true);

                      try {
                        final res = await ApiService.post(
                          '/bookings/${b.id}/request-refund',
                          {
                            'reason': reasonCtrl.text.trim().isEmpty
                                ? 'Customer requested refund'
                                : reasonCtrl.text.trim(),
                          },
                        );

                        if (ctx.mounted) Navigator.pop(ctx);

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res['message']?.toString() ?? 'Refund requested',
                              ),
                            ),
                          );
                        }

                        await _loadData();
                      } catch (e) {
                        _showError(e);
                      } finally {
                        if (ctx.mounted) {
                          setModalState(() => submitting = false);
                        }
                      }
                    },
              child: const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _subscribeToPlan(MembershipPlanModel plan) async {
    String method = AppFormatters.paymentMethods.first;
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Subscribe: ${plan.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${AppFormatters.currency(plan.price)} for ${plan.durationDays} days (${plan.discountPercent.toStringAsFixed(0)}% parking discount)',
                style: AppTypography.bodyMedium,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: method,
                dropdownColor: AppColors.surfaceElevated,
                decoration: const InputDecoration(
                  labelText: 'Payment Method',
                ),
                items: AppFormatters.paymentMethods
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) => setModalState(() => method = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      setModalState(() => submitting = true);

                      try {
                        final res = await ApiService.post(
                          '/bookings/subscribe/${plan.id}',
                          {'paymentMethod': method},
                        );

                        if (ctx.mounted) Navigator.pop(ctx);

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res['message']?.toString() ?? 'Membership activated!',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }

                        await _loadData();
                      } catch (e) {
                        _showError(e);
                      } finally {
                        if (ctx.mounted) {
                          setModalState(() => submitting = false);
                        }
                      }
                    },
              child: const Text('Activate Membership'),
            ),
          ],
        ),
      ),
    );
  }

  void _showError(Object e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString().replaceAll('Exception: ', '')),
        backgroundColor: AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;

    final liveCount = _bookings.where((b) => b.isLive).length;

    final unpaidCount = _bookings
        .where(
          (b) =>
              !b.isPaid &&
              b.status != 'CANCELLED' &&
              b.finalAmount > 0,
        )
        .length;

    final destinations = [
      const NavDestination(
        label: 'Overview',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      const NavDestination(
        label: 'Parking Slots',
        icon: Icons.local_parking_outlined,
        selectedIcon: Icons.local_parking_rounded,
      ),
      NavDestination(
        label: 'Vehicles & Entry',
        icon: Icons.directions_car_outlined,
        selectedIcon: Icons.directions_car_rounded,
        badgeCount: liveCount,
      ),
      const NavDestination(
        label: 'History',
        icon: Icons.history_outlined,
        selectedIcon: Icons.history_rounded,
      ),
      const NavDestination(
        label: 'Memberships',
        icon: Icons.card_membership_outlined,
        selectedIcon: Icons.card_membership_rounded,
      ),
      NavDestination(
        label: 'Payments',
        icon: Icons.payments_outlined,
        selectedIcon: Icons.payments_rounded,
        badgeCount: unpaidCount,
      ),
      const NavDestination(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final titles = [
      ('Customer Workspace', 'Welcome back, ${user?.name ?? 'Driver'}'),
      ('Available Parking Slots', 'Browse live availability and reserve spaces across partner facilities'),
      ('Vehicles & Entry/Exit', 'Manage registered plates and live parking check-in / checkout'),
      ('Parking History', 'Review completed trips, overtime breakdowns, and refund requests'),
      ('Membership Passes', 'Manage active subscriptions and unlock discounted parking tariffs'),
      ('Payments & Invoices', 'Settle dues and download verified transaction receipts'),
      ('Profile & Settings', 'Account credentials, security, and workspace configuration'),
    ];

    Widget activeBody;

    if (_loading) {
      activeBody = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      activeBody = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: 'Unable to Load Parking Data',
            message: _error!,
            actionLabel: 'Retry Connection',
            onAction: _loadData,
          ),
        ),
      );
    } else {
      switch (_navIndex) {
        case 0:
          activeBody = _buildOverviewTab(user?.name ?? 'Driver');
          break;

        case 1:
          activeBody = _buildSlotsTab();
          break;

        case 2:
          activeBody = UserVehiclesAndSessionsTab(
            vehicles: _vehicles,
            bookings: _bookings,
            slotById: _slotById,
            companyById: _companyById,
            onRefresh: _loadData,
            onCheckIn: _checkInBooking,
            onCheckout: _checkoutBooking,
            onCancel: _cancelBooking,
            onPay: _payBooking,
          );
          break;

        case 3:
          activeBody = UserHistoryTab(
            bookings: _bookings,
            slotById: _slotById,
            companyById: _companyById,
            onPay: _payBooking,
            onRequestRefund: _requestRefund,
          );
          break;

        case 4:
          activeBody = UserSubscriptionsTab(
            subscriptions: _subscriptions,
            plans: _plans,
            companyById: _companyById,
            onSubscribe: _subscribeToPlan,
          );
          break;

        case 5:
          activeBody = UserPaymentsTab(
            bookings: _bookings,
            payments: _payments,
            onPay: _payBooking,
          );
          break;

        default:
          activeBody = const ProfileSettingsScreen();
      }
    }

    // Embedded Customer View navigation
    if (widget.embedded) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: destinations.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      avatar: Icon(
                        item.icon,
                        size: 18,
                      ),
                      label: Text(item.label),
                      selected: _navIndex == index,
                      onSelected: (_) {
                        setState(() => _navIndex = index);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(child: activeBody),
        ],
      );
    }

    // Normal Customer Dashboard
    return SaasShell(
      pageTitle: titles[_navIndex].$1,
      pageSubtitle: titles[_navIndex].$2,
      destinations: destinations,
      currentIndex: _navIndex,
      onSelectIndex: (idx) => setState(() => _navIndex = idx),
      onRefresh: _loadData,
      headerActions: [
        ElevatedButton.icon(
          onPressed: () => setState(() => _navIndex = 1),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Find Parking'),
        ),
      ],
      onAdminViewToggle: () => setState(() {}),
      body: activeBody,
    );
  }

  Widget _buildOverviewTab(String userName) {
    final availableCount = _slots.where((s) => s.isAvailable).length;
    final occupiedCount = _slots.where((s) => s.isOccupied).length;
    final reservedCount = _slots.where((s) => s.isReserved).length;
    final liveBookings = _bookings.where((b) => b.isLive).toList();
    final activeSub = _subscriptions.where((s) => s.isActive).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 1000
                  ? 4
                  : (constraints.maxWidth >= 580 ? 2 : 1);

              const spacing = 14.0;
              final cardWidth =
                  (constraints.maxWidth - spacing * (cols - 1)) / cols;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: KpiCard(
                      label: 'Available Spaces',
                      value: '$availableCount',
                      icon: Icons.check_circle_outline_rounded,
                      accentColor: AppColors.success,
                      subtitle: 'Across ${_companies.length} partner facilities',
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: KpiCard(
                      label: 'Occupied Spaces',
                      value: '$occupiedCount',
                      icon: Icons.directions_car_filled_outlined,
                      accentColor: AppColors.error,
                      subtitle: '$reservedCount reserved slots',
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: KpiCard(
                      label: 'Active Sessions',
                      value: '${liveBookings.length}',
                      icon: Icons.timer_outlined,
                      accentColor: AppColors.primary,
                      subtitle: '${_vehicles.length} registered vehicles',
                      onTap: () => setState(() => _navIndex = 2),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: KpiCard(
                      label: 'Membership Status',
                      value: activeSub.isNotEmpty
                          ? activeSub.first.planName
                          : 'Standard',
                      icon: Icons.workspace_premium_outlined,
                      accentColor: AppColors.secondary,
                      subtitle: activeSub.isNotEmpty
                          ? '${activeSub.first.discountPercent.toStringAsFixed(0)}% rate discount active'
                          : 'Upgrade for discounted rates',
                      onTap: () => setState(() => _navIndex = 4),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 960;

              final activeSessionCard = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Live Parking Monitor',
                    subtitle:
                        'Real-time duration and tariff calculation for active vehicles.',
                    trailing: TextButton(
                      onPressed: () => setState(() => _navIndex = 2),
                      child: const Text('Manage All'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (liveBookings.isEmpty)
                    EmptyStateWidget(
                      icon: Icons.local_parking_rounded,
                      title: 'No Active Parking Session',
                      message:
                          'You currently have no parked or pre-booked vehicles. Reserve an open slot in seconds.',
                      actionLabel: 'Browse Open Slots',
                      onAction: () => setState(() => _navIndex = 1),
                    )
                  else
                    ...liveBookings.map((b) {
                      final slot = _slotById[b.slotId];
                      final comp = _companyById[b.companyId];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: b.status == 'OVERDUE'
                                ? AppColors.error.withValues(alpha: 0.45)
                                : AppColors.primary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            b.vehicleNumber,
                                            style: AppTypography.headlineMedium,
                                          ),
                                          const SizedBox(width: 10),
                                          StatusBadge(status: b.status),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${comp?.name ?? 'Facility #${b.companyId}'} • Slot ${slot?.slotNumber ?? '#${b.slotId}'}',
                                        style: AppTypography.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Estimated Charge',
                                      style: AppTypography.bodySmall,
                                    ),
                                    Text(
                                      AppFormatters.currency(b.finalAmount),
                                      style: AppTypography.headlineLarge.copyWith(
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 22),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Expected Exit: ${AppFormatters.shortTime(b.expectedExitTime)}',
                                  style: AppTypography.bodyMedium,
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    if (b.status == 'PRE_BOOKED')
                                      ElevatedButton(
                                        onPressed: () => _checkInBooking(b),
                                        child: const Text('Check In'),
                                      ),
                                    if (b.status == 'ACTIVE' ||
                                        b.status == 'OVERDUE')
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                        ),
                                        onPressed: () => _checkoutBooking(b),
                                        child: const Text('Checkout'),
                                      ),
                                    if (!b.isPaid)
                                      OutlinedButton(
                                        onPressed: () => _payBooking(b),
                                        child: const Text('Pay Now'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              );

              final chartWidget = OccupancyDonutChart(
                available: availableCount,
                occupied: occupiedCount,
                reserved: reservedCount,
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: activeSessionCard),
                    const SizedBox(width: 20),
                    Expanded(flex: 4, child: chartWidget),
                  ],
                );
              }

              return Column(
                children: [
                  activeSessionCard,
                  const SizedBox(height: 20),
                  chartWidget,
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Recent Parking Activity',
            subtitle: 'Latest sessions and booking receipts.',
            trailing: TextButton(
              onPressed: () => setState(() => _navIndex = 3),
              child: const Text('Full History'),
            ),
          ),
          const SizedBox(height: 12),
          if (_bookings.isEmpty)
            const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Booking History Yet',
              message:
                  'Your completed and active parking sessions will appear here.',
            )
          else
            Column(
              children: _bookings.take(5).map((b) {
                final slot = _slotById[b.slotId];
                final comp = _companyById[b.companyId];

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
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
                                Text(
                                  'Booking #${b.id}',
                                  style: AppTypography.titleMedium,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '• ${b.vehicleNumber}',
                                  style: AppTypography.bodyMedium,
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(status: b.status),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${comp?.name ?? 'Facility #${b.companyId}'} • Slot ${slot?.slotNumber ?? '#${b.slotId}'} • ${AppFormatters.dateTime(b.entryTime)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.currency(b.finalAmount),
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.textPrimary,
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

  Widget _buildSlotsTab() {
    final filteredSlots = _slots.where((s) {
      if (_selectedCompanyId != null &&
          s.companyId != _selectedCompanyId) {
        return false;
      }

      if (_selectedVehicleType != 'ALL' &&
          s.vehicleType != _selectedVehicleType) {
        return false;
      }

      if (_selectedSlotStatus != 'ALL' &&
          s.status != _selectedSlotStatus) {
        return false;
      }

      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 260,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _selectedCompanyId,
                        dropdownColor: AppColors.surfaceElevated,
                        decoration: const InputDecoration(
                          labelText: 'Parking Operator / Company',
                          isDense: true,
                          prefixIcon: Icon(
                            Icons.business_outlined,
                            size: 19,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All Partner Companies'),
                          ),
                          ..._companies.map(
                            (c) => DropdownMenuItem<int?>(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => _selectedCompanyId = v),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['ALL', ...AppFormatters.vehicleTypes].map((vt) {
                        return ChoiceChip(
                          label: Text(vt),
                          selected: _selectedVehicleType == vt,
                          onSelected: (_) =>
                              setState(() => _selectedVehicleType = vt),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['AVAILABLE', 'ALL', 'OCCUPIED', 'RESERVED'].map((st) {
                    return FilterChip(
                      label: Text('Status: $st'),
                      selected: _selectedSlotStatus == st,
                      onSelected: (_) =>
                          setState(() => _selectedSlotStatus = st),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Parking Grid (${filteredSlots.length} Spaces)',
            subtitle:
                'Select any available slot to start instant parking or schedule a pre-booking.',
          ),
          const SizedBox(height: 14),
          if (filteredSlots.isEmpty)
            const EmptyStateWidget(
              icon: Icons.search_off_rounded,
              title: 'No Parking Slots Match Your Filters',
              message:
                  'Try switching the status filter to ALL or selecting a different vehicle category.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 1150
                    ? 4
                    : (constraints.maxWidth >= 820
                        ? 3
                        : (constraints.maxWidth >= 520 ? 2 : 1));

                const spacing = 14.0;
                final width =
                    (constraints.maxWidth - spacing * (cols - 1)) / cols;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: filteredSlots.map((slot) {
                    return SizedBox(
                      width: width,
                      child: ParkingSlotCard(
                        slot: slot,
                        companyName: _companyById[slot.companyId]?.name,
                        actionLabel:
                            slot.isAvailable ? 'Park / Pre-Book' : null,
                        onAction: slot.isAvailable
                            ? () => _openBookingDialog(slot)
                            : null,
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
