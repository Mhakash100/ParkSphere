import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/booking_model.dart';
import '../../models/parking_slot_model.dart';
import '../../models/payment_model.dart';
import '../../models/user_model.dart';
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

class ManagerDashboard extends StatefulWidget {
  const ManagerDashboard({super.key});

  @override
  State<ManagerDashboard> createState() => _ManagerDashboardState();
}

class _ManagerDashboardState extends State<ManagerDashboard> {
  int _navIndex = 0;
  bool _loading = true;
  String? _error;

  List<ParkingSlotModel> _slots = [];
  List<BookingModel> _bookings = [];
  List<UserModel> _customers = [];
  List<PaymentTransactionModel> _transactions = [];
  Map<String, dynamic> _revenueSummary = {};
  double _totalOvertimeCharges = 0.0;

  // Filters
  String _slotStatusFilter = 'ALL';
  String _slotTypeFilter = 'ALL';
  String _bookingStatusFilter = 'ALL';
  String _bookingSearch = '';
  String _customerSearch = '';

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
      final res = await ApiService.get('/manager/dashboard');
      if (!mounted) return;
      setState(() {
        _slots = ((res['slots'] as List?) ?? [])
            .map((e) => ParkingSlotModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _bookings = ((res['bookings'] as List?) ?? [])
            .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _customers = ((res['customers'] as List?) ?? [])
            .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _transactions = ((res['transactions'] as List?) ?? [])
            .map((e) => PaymentTransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _revenueSummary = (res['revenueSummary'] is Map)
            ? Map<String, dynamic>.from(res['revenueSummary'] as Map)
            : {};
        _totalOvertimeCharges =
            double.tryParse(res['totalOvertimeCharges']?.toString() ?? '') ?? 0.0;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forceCheckout(BookingModel b) async {
    try {
      final res = await ApiService.put('/manager/bookings/${b.id}/force-checkout');
      _showSnack(res['message']?.toString() ?? 'Force checkout completed', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _markNoShow(BookingModel b) async {
    try {
      final res = await ApiService.put('/manager/bookings/${b.id}/mark-no-show');
      _showSnack(res['message']?.toString() ?? 'Marked as no-show', AppColors.warning);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _processRefund(BookingModel b, bool approve) async {
    try {
      final res = await ApiService.put('/bookings/${b.id}/process-refund', {
        'approve': approve,
        'refundAmount': b.refundAmount > 0 ? b.refundAmount : b.finalAmount,
      });
      _showSnack(
        res['message']?.toString() ?? (approve ? 'Refund approved' : 'Refund rejected'),
        approve ? AppColors.success : AppColors.warning,
      );
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _approveCustomer(UserModel u) async {
    try {
      final res = await ApiService.put('/manager/users/${u.id}/approve');
      _showSnack(res['message']?.toString() ?? 'Customer approved', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _removeCustomer(UserModel u) async {
    try {
      final res = await ApiService.delete('/manager/users/${u.id}');
      _showSnack(res['message']?.toString() ?? 'Customer removed');
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  void _showSnack(String msg, [Color? color]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;
    final isWorker = role == 'WORKER';
    final liveBookingsCount = _bookings.where((b) => b.isLive).length;
    final pendingCustomers = _customers.where((c) => c.status == 'PENDING').length;

    final destinations = [
      const NavDestination(
        label: 'Operations',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      const NavDestination(
        label: 'Parking Slots',
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
      NavDestination(
        label: 'Bookings & Gate',
        icon: Icons.directions_car_outlined,
        selectedIcon: Icons.directions_car_rounded,
        badgeCount: liveBookingsCount,
      ),
      NavDestination(
        label: 'Customers',
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
        badgeCount: pendingCustomers,
      ),
      const NavDestination(
        label: 'Reports',
        icon: Icons.analytics_outlined,
        selectedIcon: Icons.analytics_rounded,
      ),
      const NavDestination(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final titles = [
      (isWorker ? 'Attendant Operations' : 'Manager Operations Console', 'Real-time facility occupancy, gate activity, and session control'),
      ('Live Parking Grid', 'Monitor slot occupancy, vehicle plates, and active rates (read-only)'),
      ('Bookings & Gate Control', 'Force checkout overdue vehicles, mark no-shows, and review refunds'),
      ('Customer Directory', 'Verify registered customer accounts and manage platform access'),
      ('Operational Financial Summary', 'Daily, weekly, and monthly collection metrics and transaction ledger'),
      ('Profile & Settings', 'Staff identity, assigned company hub, and session security'),
    ];

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: 'Operations Feed Unavailable',
            message: _error!,
            actionLabel: 'Retry',
            onAction: _loadData,
          ),
        ),
      );
    } else {
      switch (_navIndex) {
        case 0:
          body = _buildOverviewTab();
          break;
        case 1:
          body = _buildSlotsTab();
          break;
        case 2:
          body = _buildBookingsTab();
          break;
        case 3:
          body = _buildCustomersTab();
          break;
        case 4:
          body = _buildReportsTab();
          break;
        default:
          body = const ProfileSettingsScreen();
      }
    }

    return SaasShell(
      pageTitle: titles[_navIndex].$1,
      pageSubtitle: titles[_navIndex].$2,
      destinations: destinations,
      currentIndex: _navIndex,
      onSelectIndex: (i) => setState(() => _navIndex = i),
      onRefresh: _loadData,
      onAdminViewToggle: () => setState(() {}),
      body: body,
    );
  }

  Widget _buildOverviewTab() {
    final available = _slots.where((s) => s.isAvailable).length;
    final occupied = _slots.where((s) => s.isOccupied).length;
    final reserved = _slots.where((s) => s.isReserved).length;
    final dailyIncome = double.tryParse(_revenueSummary['dailyIncome']?.toString() ?? '') ?? 0.0;
    final weeklyIncome = double.tryParse(_revenueSummary['weeklyIncome']?.toString() ?? '') ?? 0.0;
    final monthlyIncome = double.tryParse(_revenueSummary['monthlyIncome']?.toString() ?? '') ?? 0.0;
    final liveBookings = _bookings.where((b) => b.isLive).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 1000 ? 4 : (constraints.maxWidth >= 560 ? 2 : 1);
              const spacing = 14.0;
              final width = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: width,
                    child: KpiCard(
                      label: 'Available Spaces',
                      value: '$available',
                      icon: Icons.check_circle_outline_rounded,
                      accentColor: AppColors.success,
                      subtitle: 'Of ${_slots.length} total facility slots',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: KpiCard(
                      label: 'Occupied Spaces',
                      value: '$occupied',
                      icon: Icons.directions_car_rounded,
                      accentColor: AppColors.error,
                      subtitle: '$reserved reserved slots',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: KpiCard(
                      label: "Today's Revenue",
                      value: AppFormatters.currency(dailyIncome),
                      icon: Icons.today_rounded,
                      accentColor: AppColors.primary,
                      subtitle: 'Weekly: ${AppFormatters.currency(weeklyIncome)}',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: KpiCard(
                      label: 'Overtime Surcharges',
                      value: AppFormatters.currency(_totalOvertimeCharges),
                      icon: Icons.more_time_rounded,
                      accentColor: AppColors.warning,
                      subtitle: '${liveBookings.length} live sessions',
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
              final donut = OccupancyDonutChart(
                available: available,
                occupied: occupied,
                reserved: reserved,
              );
              final revChart = RevenueBarChart(
                title: 'Collection Velocity',
                subtitle: 'Verified facility revenue across reporting windows',
                items: [
                  ChartBarItem(label: 'Daily Income (24h)', value: dailyIncome, color: AppColors.success),
                  ChartBarItem(label: 'Weekly Income (7d)', value: weeklyIncome, color: AppColors.primary),
                  ChartBarItem(label: 'Monthly Income (30d)', value: monthlyIncome, color: AppColors.secondary),
                ],
              );
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: donut),
                    const SizedBox(width: 20),
                    Expanded(child: revChart),
                  ],
                );
              }
              return Column(
                children: [
                  donut,
                  const SizedBox(height: 16),
                  revChart,
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Active & Overdue Gate Sessions (${liveBookings.length})',
            subtitle: 'Vehicles currently occupying or reserved in company bays.',
            trailing: TextButton(
              onPressed: () => setState(() => _navIndex = 2),
              child: const Text('All Bookings'),
            ),
          ),
          const SizedBox(height: 12),
          if (liveBookings.isEmpty)
            const EmptyStateWidget(
              icon: Icons.local_parking_outlined,
              title: 'No Active Vehicles On-Site',
              message: 'All bays are clear or awaiting scheduled arrivals.',
            )
          else
            Column(
              children: liveBookings.take(6).map((b) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: b.status == 'OVERDUE'
                          ? AppColors.error.withValues(alpha: 0.45)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('Booking #${b.id} • ${b.vehicleNumber}', style: AppTypography.titleMedium),
                                const SizedBox(width: 8),
                                StatusBadge(status: b.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Slot #${b.slotId} (${b.vehicleType}) • Expected Exit: ${AppFormatters.shortTime(b.expectedExitTime)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.currency(b.finalAmount),
                        style: AppTypography.titleMedium.copyWith(color: AppColors.secondary),
                      ),
                      const SizedBox(width: 12),
                      if (b.status == 'ACTIVE' || b.status == 'OVERDUE')
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
                          onPressed: () => _forceCheckout(b),
                          child: const Text('Force Exit'),
                        )
                      else if (b.status == 'PRE_BOOKED')
                        OutlinedButton(
                          onPressed: () => _markNoShow(b),
                          child: const Text('No-Show'),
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
    final filtered = _slots.where((s) {
      if (_slotStatusFilter != 'ALL' && s.status != _slotStatusFilter) return false;
      if (_slotTypeFilter != 'ALL' && s.vehicleType != _slotTypeFilter) return false;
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
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...['ALL', 'AVAILABLE', 'OCCUPIED', 'RESERVED'].map(
                  (st) => ChoiceChip(
                    label: Text(st),
                    selected: _slotStatusFilter == st,
                    onSelected: (_) => setState(() => _slotStatusFilter = st),
                  ),
                ),
                const SizedBox(width: 12),
                ...['ALL', ...AppFormatters.vehicleTypes].map(
                  (vt) => FilterChip(
                    label: Text(vt),
                    selected: _slotTypeFilter == vt,
                    onSelected: (_) => setState(() => _slotTypeFilter = vt),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Facility Parking Bays (${filtered.length})',
            subtitle: 'Live occupancy state and vehicle assignments across your facility.',
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.grid_off_rounded,
              title: 'No Slots Match Filter',
              message: 'Clear or adjust your status/vehicle type filters to inspect bays.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 1150
                    ? 4
                    : (constraints.maxWidth >= 820 ? 3 : (constraints.maxWidth >= 520 ? 2 : 1));
                const spacing = 14.0;
                final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: filtered
                      .map(
                        (s) => SizedBox(
                          width: w,
                          child: ParkingSlotCard(slot: s, showVehicleDetails: true),
                        ),
                      )
                      .toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBookingsTab() {
    final filtered = _bookings.where((b) {
      if (_bookingStatusFilter != 'ALL' && b.status != _bookingStatusFilter) return false;
      if (_bookingSearch.isNotEmpty) {
        final q = _bookingSearch.toLowerCase();
        return b.vehicleNumber.toLowerCase().contains(q) || '#${b.id}'.contains(q);
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (v) => setState(() => _bookingSearch = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search plate or booking #...',
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                    isDense: true,
                  ),
                ),
              ),
              ...['ALL', 'ACTIVE', 'OVERDUE', 'PRE_BOOKED', 'COMPLETED', 'NO_SHOW', 'CANCELLED'].map(
                (st) => ChoiceChip(
                  label: Text(st.replaceAll('_', ' ')),
                  selected: _bookingStatusFilter == st,
                  onSelected: (_) => setState(() => _bookingStatusFilter = st),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.event_busy_outlined,
              title: 'No Bookings Found',
              message: 'No facility bookings match your active filter criteria.',
            )
          else
            Column(
              children: filtered.map((b) {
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
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('Booking #${b.id}', style: AppTypography.titleMedium),
                                Text('• ${b.vehicleNumber} (${b.vehicleType})', style: AppTypography.bodyMedium),
                                StatusBadge(status: b.status),
                                StatusBadge(status: b.paymentStatus),
                                if (b.refundStatus != 'NONE')
                                  StatusBadge(status: 'REFUND ${b.refundStatus}'),
                              ],
                            ),
                          ),
                          Text(
                            AppFormatters.currency(b.finalAmount),
                            style: AppTypography.headlineMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Slot #${b.slotId} • Entry: ${AppFormatters.dateTime(b.entryTime)} • Expected Exit: ${AppFormatters.dateTime(b.expectedExitTime)}',
                        style: AppTypography.bodySmall,
                      ),
                      if (b.status == 'ACTIVE' ||
                          b.status == 'OVERDUE' ||
                          b.status == 'PRE_BOOKED' ||
                          b.refundStatus == 'REQUESTED') ...[
                        const Divider(height: 20),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            if (b.status == 'ACTIVE' || b.status == 'OVERDUE')
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
                                onPressed: () => _forceCheckout(b),
                                icon: const Icon(Icons.exit_to_app_rounded, size: 17),
                                label: const Text('Force Checkout'),
                              ),
                            if (b.status == 'PRE_BOOKED')
                              OutlinedButton.icon(
                                onPressed: () => _markNoShow(b),
                                icon: const Icon(Icons.person_off_outlined, size: 17),
                                label: const Text('Mark No-Show'),
                              ),
                            if (b.refundStatus == 'REQUESTED') ...[
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                                onPressed: () => _processRefund(b, true),
                                icon: const Icon(Icons.check_rounded, size: 17),
                                label: const Text('Approve Refund'),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                                onPressed: () => _processRefund(b, false),
                                icon: const Icon(Icons.close_rounded, size: 17),
                                label: const Text('Reject Refund'),
                              ),
                            ],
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

  Widget _buildCustomersTab() {
    final filtered = _customers.where((c) {
      if (_customerSearch.isEmpty) return true;
      final q = _customerSearch.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Registered Customers (${filtered.length})',
            subtitle: 'Approve or manage customer accounts using ParkSphere.',
            trailing: SizedBox(
              width: 260,
              child: TextField(
                onChanged: (v) => setState(() => _customerSearch = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search name, email, phone...',
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                  isDense: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.people_outline_rounded,
              title: 'No Customers Found',
              message: 'No customer records match your search query.',
            )
          else
            Column(
              children: filtered.map((c) {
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
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.16),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c.name, style: AppTypography.titleMedium),
                                const SizedBox(width: 8),
                                StatusBadge(status: c.status),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.email}${c.phone.isNotEmpty ? ' • ${c.phone}' : ''}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (c.status != 'APPROVED')
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                            onPressed: () => _approveCustomer(c),
                            child: const Text('Approve'),
                          ),
                        ),
                      IconButton(
                        tooltip: 'Remove Customer',
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                        onPressed: () => _removeCustomer(c),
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

  Widget _buildReportsTab() {
    final daily = double.tryParse(_revenueSummary['dailyIncome']?.toString() ?? '') ?? 0.0;
    final weekly = double.tryParse(_revenueSummary['weeklyIncome']?.toString() ?? '') ?? 0.0;
    final monthly = double.tryParse(_revenueSummary['monthlyIncome']?.toString() ?? '') ?? 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RevenueBarChart(
            title: 'Facility Revenue Summary',
            subtitle: 'Verified payment inflow across daily, weekly, and monthly periods',
            items: [
              ChartBarItem(label: 'Daily Income', value: daily, color: AppColors.success),
              ChartBarItem(label: 'Weekly Income', value: weekly, color: AppColors.primary),
              ChartBarItem(label: 'Monthly Income', value: monthly, color: AppColors.secondary),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Company Payment Transactions (${_transactions.length})',
            subtitle: 'Audit trail of verified parking fees, memberships, and refunds.',
          ),
          const SizedBox(height: 12),
          if (_transactions.isEmpty)
            const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Transactions Recorded',
              message: 'Verified facility payment records will appear here.',
            )
          else
            Column(
              children: _transactions.map((tx) {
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
                          Text(AppFormatters.currency(tx.finalAmount), style: AppTypography.titleMedium),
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
