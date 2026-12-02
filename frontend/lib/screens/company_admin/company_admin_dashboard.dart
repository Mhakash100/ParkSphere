import 'package:flutter/material.dart';
import '../../models/booking_model.dart';
import '../../models/company_model.dart';
import '../../models/parking_slot_model.dart';
import '../../models/payment_model.dart';
import '../../models/subscription_model.dart';
import '../../models/user_model.dart';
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
import 'company_admin_rates_tab.dart';

class CompanyAdminDashboard extends StatefulWidget {
  const CompanyAdminDashboard({super.key});

  @override
  State<CompanyAdminDashboard> createState() => _CompanyAdminDashboardState();
}

class _CompanyAdminDashboardState extends State<CompanyAdminDashboard> {
  int _navIndex = 0;
  bool _loading = true;
  String? _error;

  CompanyModel? _company;
  List<ParkingSlotModel> _slots = [];
  List<UserModel> _staff = [];
  List<UserModel> _customers = [];
  List<BookingModel> _bookings = [];
  List<PaymentTransactionModel> _transactions = [];
  List<MembershipPlanModel> _plans = [];

  double _grossIncome = 0.0;
  double _platformFee1Percent = 0.0;
  double _netIncome = 0.0;
  double _totalOvertimeCharges = 0.0;
  Map<String, dynamic> _revenueSummary = {};

  String _slotTypeFilter = 'ALL';
  String _bookingStatusFilter = 'ALL';
  String _userSearch = '';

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
      final res = await ApiService.get('/company-admin/dashboard');
      if (!mounted) return;
      setState(() {
        _company = res['company'] is Map
            ? CompanyModel.fromJson(Map<String, dynamic>.from(res['company'] as Map))
            : null;
        _slots = ((res['slots'] as List?) ?? [])
            .map((e) => ParkingSlotModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _staff = ((res['staff'] as List?) ?? [])
            .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _customers = ((res['customers'] as List?) ?? [])
            .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _bookings = ((res['bookings'] as List?) ?? [])
            .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _transactions = ((res['transactions'] as List?) ?? [])
            .map((e) => PaymentTransactionModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _plans = ((res['plans'] as List?) ?? [])
            .map((e) => MembershipPlanModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        _grossIncome = double.tryParse(res['grossIncome']?.toString() ?? '') ?? 0.0;
        _platformFee1Percent = double.tryParse(res['platformFee1Percent']?.toString() ?? '') ?? 0.0;
        _netIncome = double.tryParse(res['netIncome']?.toString() ?? '') ?? 0.0;
        _totalOvertimeCharges = double.tryParse(res['totalOvertimeCharges']?.toString() ?? '') ?? 0.0;
        _revenueSummary = (res['revenueSummary'] is Map)
            ? Map<String, dynamic>.from(res['revenueSummary'] as Map)
            : {};
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, [Color? color]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Future<void> _showAddSlotsDialog() async {
    String vehicleType = 'CAR';
    final countCtrl = TextEditingController(text: '5');
    final floorCtrl = TextEditingController(text: 'Ground');
    final rateCtrl = TextEditingController(text: '2.00');
    final multCtrl = TextEditingController(text: '1.5');
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Parking Slots'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: vehicleType,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(labelText: 'Vehicle Category'),
                  items: AppFormatters.vehicleTypes
                      .map((vt) => DropdownMenuItem(value: vt, child: Text(vt)))
                      .toList(),
                  onChanged: (v) => setModalState(() => vehicleType = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: countCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Number of Slots'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: floorCtrl,
                        decoration: const InputDecoration(labelText: 'Floor / Zone'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Rate (৳/min)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: multCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Overtime Multiplier'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final count = int.tryParse(countCtrl.text.trim()) ?? 0;
                      final rate = double.tryParse(rateCtrl.text.trim()) ?? 0.0;
                      if (count <= 0 || rate <= 0) return;
                      setModalState(() => saving = true);
                      try {
                        final res = await ApiService.post('/company-admin/slots', {
                          'vehicleType': vehicleType,
                          'count': count,
                          'floor': floorCtrl.text.trim().isEmpty ? 'Ground' : floorCtrl.text.trim(),
                          'perMinuteRate': rate.toStringAsFixed(2),
                          'overtimeMultiplier': double.tryParse(multCtrl.text.trim()) ?? 1.5,
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack(res['message']?.toString() ?? 'Slots added!', AppColors.success);
                        await _loadData();
                      } catch (e) {
                        _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
                      } finally {
                        if (ctx.mounted) setModalState(() => saving = false);
                      }
                    },
              child: const Text('Generate Slots'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddUserDialog() async {
    String role = 'MANAGER';
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Staff Account'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: role,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(labelText: 'Account Role'),
                  items: const [
                    DropdownMenuItem(value: 'MANAGER', child: Text('Parking Manager')),
                    DropdownMenuItem(value: 'WORKER', child: Text('Parking Worker')),
                  ],
                  onChanged: (v) => setModalState(() => role = v!),
                ),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 12),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Address')),
                const SizedBox(height: 12),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password (8+ chars, not numbers only)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setModalState(() => saving = true);
                      try {
                        final res = await ApiService.post('/company-admin/users', {
                          'role': role,
                          'name': nameCtrl.text.trim(),
                          'email': emailCtrl.text.trim(),
                          'phone': phoneCtrl.text.trim(),
                          'password': passCtrl.text.trim(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack(res['message']?.toString() ?? 'User added!', AppColors.success);
                        await _loadData();
                      } catch (e) {
                        _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
                      } finally {
                        if (ctx.mounted) setModalState(() => saving = false);
                      }
                    },
              child: const Text('Create User'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreatePlanDialog() async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '500.00');
    final daysCtrl = TextEditingController(text: '30');
    final discountCtrl = TextEditingController(text: '15');
    final benefitsCtrl = TextEditingController(text: '15% Off All Parking|Priority Slot Access|24/7 Support');
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create Membership Plan'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Plan Name', hintText: 'e.g. Executive Monthly Pass'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Price (৳)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: daysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Duration (Days)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: discountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Discount Percentage (%)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: benefitsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Benefits (separated by |)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                      if (nameCtrl.text.trim().isEmpty || price <= 0) return;
                      setModalState(() => saving = true);
                      try {
                        final res = await ApiService.post('/company-admin/plans', {
                          'name': nameCtrl.text.trim(),
                          'price': price.toStringAsFixed(2),
                          'durationDays': int.tryParse(daysCtrl.text.trim()) ?? 30,
                          'discountPercent': double.tryParse(discountCtrl.text.trim()) ?? 10.0,
                          'benefitsCsv': benefitsCtrl.text.trim(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack(res['message']?.toString() ?? 'Plan published!', AppColors.success);
                        await _loadData();
                      } catch (e) {
                        _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
                      } finally {
                        if (ctx.mounted) setModalState(() => saving = false);
                      }
                    },
              child: const Text('Publish Plan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _approveUser(UserModel u) async {
    try {
      final res = await ApiService.put('/company-admin/users/${u.id}/approve');
      _showSnack(res['message']?.toString() ?? 'User approved', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _removeUser(UserModel u) async {
    try {
      final res = await ApiService.delete('/company-admin/users/${u.id}');
      _showSnack(res['message']?.toString() ?? 'User removed');
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _forceCheckout(BookingModel b) async {
    try {
      final res = await ApiService.put('/company-admin/bookings/${b.id}/force-checkout');
      _showSnack(res['message']?.toString() ?? 'Force checkout completed', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _markNoShow(BookingModel b) async {
    try {
      final res = await ApiService.put('/company-admin/bookings/${b.id}/mark-no-show');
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
      _showSnack(res['message']?.toString() ?? 'Refund updated', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingStaffCount = _staff.where((u) => u.status == 'PENDING').length;
    final refundRequestsCount = _bookings.where((b) => b.refundStatus == 'REQUESTED').length;

    final destinations = [
      const NavDestination(
        label: 'Overview',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      const NavDestination(
        label: 'Slots',
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
      const NavDestination(
        label: 'Parking Rates',
        icon: Icons.price_change_outlined,
        selectedIcon: Icons.price_change_rounded,
      ),
      NavDestination(
        label: 'Bookings',
        icon: Icons.directions_car_outlined,
        selectedIcon: Icons.directions_car_rounded,
        badgeCount: refundRequestsCount,
      ),
      NavDestination(
        label: 'Staff & Users',
        icon: Icons.group_outlined,
        selectedIcon: Icons.group_rounded,
        badgeCount: pendingStaffCount,
      ),
      const NavDestination(
        label: 'Memberships',
        icon: Icons.card_membership_outlined,
        selectedIcon: Icons.card_membership_rounded,
      ),
      const NavDestination(
        label: 'Reports',
        icon: Icons.bar_chart_outlined,
        selectedIcon: Icons.bar_chart_rounded,
      ),
      const NavDestination(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final companyLabel = _company?.name ?? 'Company Workspace';
    final titles = [
      (companyLabel, 'Executive parking operations, net revenue, and capacity telemetry'),
      ('Slot Capacity & Grid', 'Inspect bays and provision new vehicle parking spaces'),
      ('Parking Rate Management', 'Configure per-minute tariffs and overtime multipliers'),
      ('Bookings & Refund Queue', 'Monitor company bookings, force exits, and process refunds'),
      ('Staff & User Directory', 'Approve Managers/Workers and manage user access'),
      ('Membership Plans', 'Create and manage recurring customer discount tiers'),
      ('Financial & Utilization Reports', 'Gross vs. net revenue, platform fees, and payment audit trail'),
      ('Profile & Settings', 'Administrator account details and security'),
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
            title: 'Company Dashboard Unavailable',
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
          body = CompanyAdminRatesTab(slots: _slots, onUpdated: _loadData);
          break;
        case 3:
          body = _buildBookingsTab();
          break;
        case 4:
          body = _buildUsersTab();
          break;
        case 5:
          body = _buildPlansTab();
          break;
        case 6:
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
      headerActions: [
        OutlinedButton.icon(
          onPressed: () => setState(() => _navIndex = 2),
          icon: const Icon(Icons.price_change_outlined, size: 17, color: AppColors.secondary),
          label: const Text('Rates'),
        ),
      ],
      onAdminViewToggle: () => setState(() {}),
      body: body,
    );
  }

  Widget _buildOverviewTab() {
    final available = _slots.where((s) => s.isAvailable).length;
    final occupied = _slots.where((s) => s.isOccupied).length;
    final reserved = _slots.where((s) => s.isReserved).length;
    final daily = double.tryParse(_revenueSummary['dailyIncome']?.toString() ?? '') ?? 0.0;
    final weekly = double.tryParse(_revenueSummary['weeklyIncome']?.toString() ?? '') ?? 0.0;
    final monthly = double.tryParse(_revenueSummary['monthlyIncome']?.toString() ?? '') ?? 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 1000 ? 4 : (constraints.maxWidth >= 560 ? 2 : 1);
              const spacing = 14.0;
              final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Total Parking Spaces',
                      value: '${_slots.length}',
                      icon: Icons.grid_view_rounded,
                      accentColor: AppColors.primary,
                      subtitle: '$available open • $occupied occupied',
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Gross Revenue',
                      value: AppFormatters.currency(_grossIncome),
                      icon: Icons.payments_rounded,
                      accentColor: AppColors.success,
                      subtitle: '1% platform fee: ${AppFormatters.currency(_platformFee1Percent)}',
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Net Company Income',
                      value: AppFormatters.currency(_netIncome),
                      icon: Icons.account_balance_wallet_outlined,
                      accentColor: AppColors.secondary,
                      subtitle: 'After 1% SaaS commission',
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Total Bookings',
                      value: '${_bookings.length}',
                      icon: Icons.bookmark_added_outlined,
                      accentColor: AppColors.warning,
                      subtitle: 'Overtime fees: ${AppFormatters.currency(_totalOvertimeCharges)}',
                      onTap: () => setState(() => _navIndex = 3),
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
                title: 'Revenue Performance',
                subtitle: 'Verified company collections across reporting intervals',
                items: [
                  ChartBarItem(label: 'Daily Revenue', value: daily, color: AppColors.success),
                  ChartBarItem(label: 'Weekly Revenue', value: weekly, color: AppColors.primary),
                  ChartBarItem(label: 'Monthly Revenue', value: monthly, color: AppColors.secondary),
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
              return Column(children: [donut, const SizedBox(height: 16), revChart]);
            },
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Recent Company Bookings',
            subtitle: 'Latest vehicle check-ins, active sessions, and completed stays.',
            trailing: TextButton(
              onPressed: () => setState(() => _navIndex = 3),
              child: const Text('View All'),
            ),
          ),
          const SizedBox(height: 12),
          if (_bookings.isEmpty)
            const EmptyStateWidget(
              icon: Icons.event_note_outlined,
              title: 'No Company Bookings Yet',
              message: 'Bookings made on your parking slots will appear here in real time.',
            )
          else
            Column(
              children: _bookings.take(5).map((b) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
                                Text('Booking #${b.id}', style: AppTypography.titleMedium),
                                const SizedBox(width: 8),
                                Text('• ${b.vehicleNumber} (${b.vehicleType})', style: AppTypography.bodyMedium),
                                const SizedBox(width: 8),
                                StatusBadge(status: b.status),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Slot #${b.slotId} • Entry: ${AppFormatters.dateTime(b.entryTime)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(AppFormatters.currency(b.finalAmount), style: AppTypography.titleMedium),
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
      if (_slotTypeFilter != 'ALL' && s.vehicleType != _slotTypeFilter) return false;
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Company Parking Slots (${filtered.length})',
            subtitle: 'Monitor bay availability and add new capacity by vehicle category.',
            trailing: ElevatedButton.icon(
              onPressed: _showAddSlotsDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Parking Slots'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['ALL', ...AppFormatters.vehicleTypes].map((vt) {
              return ChoiceChip(
                label: Text(vt),
                selected: _slotTypeFilter == vt,
                onSelected: (_) => setState(() => _slotTypeFilter = vt),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            EmptyStateWidget(
              icon: Icons.local_parking_outlined,
              title: 'No Parking Slots Configured',
              message: 'Add parking slots to start accepting customer bookings.',
              actionLabel: 'Add Parking Slots',
              onAction: _showAddSlotsDialog,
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
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Company Bookings & Refund Management',
            subtitle: 'Oversee active parking sessions, mark no-shows, and resolve refund requests.',
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['ALL', 'ACTIVE', 'OVERDUE', 'PRE_BOOKED', 'COMPLETED', 'CANCELLED'].map((st) {
              return ChoiceChip(
                label: Text(st.replaceAll('_', ' ')),
                selected: _bookingStatusFilter == st,
                onSelected: (_) => setState(() => _bookingStatusFilter = st),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.event_busy_outlined,
              title: 'No Bookings in Selected View',
              message: 'Switch status filters above to inspect other company bookings.',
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
                          Text(AppFormatters.currency(b.finalAmount), style: AppTypography.headlineMedium),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Slot #${b.slotId} • Entry: ${AppFormatters.dateTime(b.entryTime)} • Exit: ${AppFormatters.dateTime(b.exitTime ?? b.expectedExitTime)}',
                        style: AppTypography.bodySmall,
                      ),
                      if (b.refundReason != null && b.refundReason!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Refund Note: ${b.refundReason}',
                          style: AppTypography.bodySmall.copyWith(color: AppColors.warning),
                        ),
                      ],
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

  Widget _buildUsersTab() {
    final allUsers = <UserModel>[
      ..._staff.where((u) => u.role != 'COMPANY_ADMIN'),
      ..._customers,
    ].where((u) {
      if (_userSearch.isEmpty) return true;
      final q = _userSearch.toLowerCase();
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.role.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Staff & Customer Accounts (${allUsers.length})',
            subtitle: 'Approve pending Managers/Workers or onboard new team members.',
            trailing: ElevatedButton.icon(
              onPressed: _showAddUserDialog,
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Add Staff / User'),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 300,
            child: TextField(
              onChanged: (v) => setState(() => _userSearch = v.trim()),
              decoration: const InputDecoration(
                hintText: 'Search name, email, or role...',
                prefixIcon: Icon(Icons.search_rounded, size: 19),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (allUsers.isEmpty)
            const EmptyStateWidget(
              icon: Icons.group_off_outlined,
              title: 'No Matching Accounts',
              message: 'No staff or customer accounts match your current search.',
            )
          else
            Column(
              children: allUsers.map((u) {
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
                          u.name.isNotEmpty ? u.name[0].toUpperCase() : 'U',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(u.name, style: AppTypography.titleMedium),
                                StatusBadge(status: u.role),
                                StatusBadge(status: u.status),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${u.email}${u.phone.isNotEmpty ? ' • ${u.phone}' : ''}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if ((u.role == 'MANAGER' || u.role == 'WORKER') &&
                          u.status != 'APPROVED' &&
                          u.status != 'REMOVED')
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                            onPressed: () => _approveUser(u),
                            child: const Text('Approve'),
                          ),
                        ),
                      if ((u.role == 'MANAGER' || u.role == 'WORKER') && u.status != 'REMOVED')
                        IconButton(
                          tooltip: 'Deactivate Staff',
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                          onPressed: () => _removeUser(u),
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

  Widget _buildPlansTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Company Membership Tiers (${_plans.length})',
            subtitle: 'Publish discounted parking subscriptions for loyal commuters and corporate fleets.',
            trailing: ElevatedButton.icon(
              onPressed: _showCreatePlanDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create Plan'),
            ),
          ),
          const SizedBox(height: 18),
          if (_plans.isEmpty)
            EmptyStateWidget(
              icon: Icons.card_membership_outlined,
              title: 'No Membership Plans Yet',
              message: 'Create a recurring pass to offer automatic percentage discounts on parking sessions.',
              actionLabel: 'Create First Plan',
              onAction: _showCreatePlanDialog,
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 960 ? 3 : (constraints.maxWidth >= 580 ? 2 : 1);
                const spacing = 16.0;
                final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: _plans.map((p) {
                    return SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(p.name, style: AppTypography.headlineMedium)),
                                StatusBadge(status: '${p.discountPercent.toStringAsFixed(0)}% OFF'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${AppFormatters.currency(p.price, decimals: 0)} / ${p.durationDays} days',
                              style: AppTypography.headlineLarge.copyWith(color: AppColors.primary),
                            ),
                            const Divider(height: 22),
                            ...p.benefits.map(
                              (b) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.success),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(b, style: AppTypography.bodyMedium)),
                                  ],
                                ),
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
            title: 'Financial & Settlement Breakdown',
            subtitle: 'Gross collections, platform commission (1%), and net company earnings',
            items: [
              ChartBarItem(label: 'Gross Income', value: _grossIncome, color: AppColors.success),
              ChartBarItem(label: 'Net Income (99%)', value: _netIncome, color: AppColors.primary),
              ChartBarItem(label: 'Platform Fee (1%)', value: _platformFee1Percent, color: AppColors.warning),
              ChartBarItem(label: 'Monthly Collection', value: monthly, color: AppColors.secondary),
              ChartBarItem(label: 'Weekly Collection', value: weekly, color: AppColors.info),
              ChartBarItem(label: 'Daily Collection', value: daily, color: AppColors.success),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Verified Transaction Ledger (${_transactions.length})',
            subtitle: 'Complete settlement history with platform commission and net payouts.',
          ),
          const SizedBox(height: 12),
          if (_transactions.isEmpty)
            const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Transactions Recorded',
              message: 'Verified customer payments and membership subscriptions will appear here.',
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
                              'Method: ${tx.paymentMethod} • Fee: ${AppFormatters.currency(tx.platformCommission)} • Net: ${AppFormatters.currency(tx.companyNetAmount)}',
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
