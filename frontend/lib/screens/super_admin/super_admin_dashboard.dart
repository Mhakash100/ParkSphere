import 'package:flutter/material.dart';
import '../../models/booking_model.dart';
import '../../models/company_model.dart';
import '../../models/payment_model.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/saas_charts.dart';
import '../../widgets/saas_shell.dart';
import '../../widgets/status_badge.dart';
import '../shared/profile_settings_screen.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  int _navIndex = 0;
  bool _loading = true;
  String? _error;

  int _totalCompanies = 0;
  int _totalUsers = 0;
  int _totalBookings = 0;
  double _totalGrossRevenue = 0.0;
  double _totalPlatformCommission = 0.0;
  int _availableSpaces = 0;
  int _occupiedSpaces = 0;
  int _reservedSpaces = 0;

  Map<String, dynamic> _revenueSummary = {};
  List<Map<String, dynamic>> _companyBreakdown = [];
  List<CompanyModel> _companies = [];
  List<UserModel> _users = [];
  List<BookingModel> _bookings = [];
  List<PaymentTransactionModel> _transactions = [];

  String _userSearch = '';
  String _userRoleFilter = 'ALL';
  String _bookingStatusFilter = 'ALL';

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
      final res = await ApiService.get('/super-admin/dashboard');
      if (!mounted) return;
      setState(() {
        _totalCompanies = int.tryParse(res['totalCompanies']?.toString() ?? '') ?? 0;
        _totalUsers = int.tryParse(res['totalUsers']?.toString() ?? '') ?? 0;
        _totalBookings = int.tryParse(res['totalBookings']?.toString() ?? '') ?? 0;
        _totalGrossRevenue = double.tryParse(res['totalGrossRevenue']?.toString() ?? '') ?? 0.0;
        _totalPlatformCommission = double.tryParse(res['totalPlatformCommission']?.toString() ?? '') ?? 0.0;
        _availableSpaces = int.tryParse(res['availableSpaces']?.toString() ?? '') ?? 0;
        _occupiedSpaces = int.tryParse(res['occupiedSpaces']?.toString() ?? '') ?? 0;
        _reservedSpaces = int.tryParse(res['reservedSpaces']?.toString() ?? '') ?? 0;

        _revenueSummary = (res['revenueSummary'] is Map)
            ? Map<String, dynamic>.from(res['revenueSummary'] as Map)
            : {};
        _companyBreakdown = ((res['companyRevenueBreakdown'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _companies = ((res['companies'] as List?) ?? [])
            .map((e) => CompanyModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _users = ((res['users'] as List?) ?? [])
            .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _bookings = ((res['bookings'] as List?) ?? [])
            .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _transactions = ((res['transactions'] as List?) ?? [])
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

  void _showSnack(String msg, [Color? color]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Future<void> _showCreateCompanyDialog() async {
    final nameCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final adminPassCtrl = TextEditingController();
    String city = 'Dhaka';
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Onboard New Parking Company'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Company Name')),
                  const SizedBox(height: 12),
                  TextField(controller: contactCtrl, decoration: const InputDecoration(labelText: 'Company Admin Name')),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Admin Email')),
                  const SizedBox(height: 12),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Contact Phone')),
                  const SizedBox(height: 12),
                  TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Facility Address')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: city,
                    dropdownColor: AppColors.surfaceElevated,
                    decoration: const InputDecoration(labelText: 'City / Location'),
                    items: AppFormatters.bangladeshCities
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setModalState(() => city = v!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: adminPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Admin Password (8+ chars, not numbers only)'),
                  ),
                ],
              ),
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
                        final res = await ApiService.post('/super-admin/companies', {
                          'name': nameCtrl.text.trim(),
                          'contactPerson': contactCtrl.text.trim(),
                          'email': emailCtrl.text.trim(),
                          'phone': phoneCtrl.text.trim(),
                          'address': addrCtrl.text.trim(),
                          'city': city,
                          'adminPassword': adminPassCtrl.text.trim(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showSnack(res['message']?.toString() ?? 'Company onboarded!', AppColors.success);
                        await _loadData();
                      } catch (e) {
                        _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
                      } finally {
                        if (ctx.mounted) setModalState(() => saving = false);
                      }
                    },
              child: const Text('Create Company'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmCompanyAction({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(width: 420, child: Text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _approveCompany(CompanyModel c) async {
    try {
      final res = await ApiService.approveCompany(c.id);
      _showSnack(res['message']?.toString() ?? 'Company approved!', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _rejectCompany(CompanyModel c) async {
    final confirmed = await _confirmCompanyAction(
      title: 'Reject Company',
      message: 'Reject "${c.name}"? This will mark the company as REJECTED and deactivate all associated company staff accounts.',
      confirmLabel: 'Reject',
    );
    if (!confirmed) return;
    try {
      final res = await ApiService.rejectCompany(c.id);
      _showSnack(res['message']?.toString() ?? 'Company rejected.', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _removeCompany(CompanyModel c) async {
    final confirmed = await _confirmCompanyAction(
      title: 'Remove Company',
      message: 'Remove "${c.name}"? This will mark the company as REMOVED, hide it from customers, deactivate all associated staff accounts, and preserve all historical records.',
      confirmLabel: 'Remove',
    );
    if (!confirmed) return;
    try {
      final res = await ApiService.removeCompany(c.id);
      _showSnack(res['message']?.toString() ?? 'Company removed.', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _approveUser(UserModel u) async {
    try {
      final res = await ApiService.put('/super-admin/users/${u.id}/approve');
      _showSnack(res['message']?.toString() ?? 'User approved!', AppColors.success);
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  Future<void> _deleteUser(UserModel u) async {
    try {
      final res = await ApiService.delete('/super-admin/users/${u.id}');
      _showSnack(res['message']?.toString() ?? 'User removed');
      await _loadData();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), AppColors.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCompanies = _companies.where((c) => c.status == 'PENDING').length;

    final destinations = [
      const NavDestination(
        label: 'Overview',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      NavDestination(
        label: 'Companies',
        icon: Icons.business_outlined,
        selectedIcon: Icons.business_rounded,
        badgeCount: pendingCompanies,
      ),
      const NavDestination(
        label: 'Platform Users',
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
      ),
      const NavDestination(
        label: 'Bookings',
        icon: Icons.local_parking_outlined,
        selectedIcon: Icons.local_parking_rounded,
      ),
      const NavDestination(
        label: 'Revenue & Reports',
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
      ('Platform Governance Console', 'Multi-tenant KPIs, gross volume, and 1% SaaS commission analytics'),
      ('Tenant Companies', 'Approve pending parking operators and provision new enterprise accounts'),
      ('Global User Directory', 'Manage Company Admins, Managers, Workers, and Customers platform-wide'),
      ('Platform-Wide Bookings', 'Real-time cross-company parking bookings and payment states'),
      ('Commission & Revenue Analytics', 'Per-company financial performance and transaction audit ledger'),
      ('Profile & Settings', 'Super Administrator account details and security'),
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
            title: 'Platform Telemetry Unavailable',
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
          body = _buildCompaniesTab();
          break;
        case 2:
          body = _buildUsersTab();
          break;
        case 3:
          body = _buildBookingsTab();
          break;
        case 4:
          body = _buildRevenueTab();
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
        ElevatedButton.icon(
          onPressed: _showCreateCompanyDialog,
          icon: const Icon(Icons.domain_add_outlined, size: 18),
          label: const Text('New Company'),
        ),
      ],
      onAdminViewToggle: () => setState(() {}),
      body: body,
    );
  }

  Widget _buildOverviewTab() {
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
                      label: 'Tenant Companies',
                      value: '$_totalCompanies',
                      icon: Icons.business_rounded,
                      accentColor: AppColors.primary,
                      subtitle: '${_companies.where((c) => c.status == 'PENDING').length} awaiting approval',
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Gross Platform Volume',
                      value: AppFormatters.currency(_totalGrossRevenue),
                      icon: Icons.payments_rounded,
                      accentColor: AppColors.success,
                      subtitle: '$_totalBookings total bookings',
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Platform Commission (1%)',
                      value: AppFormatters.currency(_totalPlatformCommission),
                      icon: Icons.account_balance_wallet_rounded,
                      accentColor: AppColors.secondary,
                      subtitle: 'Net SaaS platform earnings',
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: KpiCard(
                      label: 'Registered Users',
                      value: '$_totalUsers',
                      icon: Icons.people_alt_rounded,
                      accentColor: AppColors.warning,
                      subtitle: '${_availableSpaces + _occupiedSpaces + _reservedSpaces} global slots',
                      onTap: () => setState(() => _navIndex = 2),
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
                available: _availableSpaces,
                occupied: _occupiedSpaces,
                reserved: _reservedSpaces,
              );
              final revChart = RevenueBarChart(
                title: 'Global Revenue Velocity',
                subtitle: 'Cross-tenant verified collections by time window',
                items: [
                  ChartBarItem(label: 'Daily Volume', value: daily, color: AppColors.success),
                  ChartBarItem(label: 'Weekly Volume', value: weekly, color: AppColors.primary),
                  ChartBarItem(label: 'Monthly Volume', value: monthly, color: AppColors.secondary),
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
          RevenueBarChart(
            title: 'Gross Revenue by Tenant Company',
            subtitle: 'Comparative gross parking & membership volume per operator',
            items: _companyBreakdown.map((item) {
              final gross = double.tryParse(item['grossIncome']?.toString() ?? '') ?? 0.0;
              return ChartBarItem(
                label: '${item['companyName'] ?? 'Company'} (${item['totalSpaces'] ?? 0} slots)',
                value: gross,
                color: AppColors.primary,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCompaniesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Registered Companies (${_companies.length})',
            subtitle: 'Review pending operator applications or onboard a new enterprise tenant.',
            trailing: ElevatedButton.icon(
              onPressed: _showCreateCompanyDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Onboard Company'),
            ),
          ),
          const SizedBox(height: 16),
          if (_companies.isEmpty)
            EmptyStateWidget(
              icon: Icons.business_outlined,
              title: 'No Companies Registered',
              message: 'Onboard the first parking operator to begin multi-tenant operations.',
              actionLabel: 'Onboard Company',
              onAction: _showCreateCompanyDialog,
            )
          else
            Column(
              children: _companies.map((c) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: c.status == 'PENDING'
                          ? AppColors.warning.withValues(alpha: 0.45)
                          : AppColors.border,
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
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(c.name, style: AppTypography.headlineMedium),
                                    StatusBadge(status: c.status),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Admin: ${c.contactPerson} • ${c.email} • ${c.address}',
                                  style: AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (c.isPending) ...[
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                                  onPressed: () => _approveCompany(c),
                                  icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                                  label: const Text('Approve Company'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(color: AppColors.error),
                                  ),
                                  onPressed: () => _rejectCompany(c),
                                  icon: const Icon(Icons.cancel_outlined, size: 17),
                                  label: const Text('Reject'),
                                ),
                              ],
                              if (c.isApproved || c.isRejected)
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(color: AppColors.error),
                                  ),
                                  onPressed: () => _removeCompany(c),
                                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 17),
                                  label: const Text('Remove'),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          Text('Total Slots: ${c.totalSpaces}', style: AppTypography.titleMedium),
                          Text('Car: ${c.carSpaces}', style: AppTypography.bodySmall),
                          Text('Motorcycle: ${c.motorcycleSpaces}', style: AppTypography.bodySmall),
                          Text('SUV: ${c.suvSpaces}', style: AppTypography.bodySmall),
                          Text('Van: ${c.vanSpaces}', style: AppTypography.bodySmall),
                          Text('Other: ${c.otherSpaces}', style: AppTypography.bodySmall),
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

  Widget _buildUsersTab() {
    final filtered = _users.where((u) {
      if (_userRoleFilter != 'ALL' && u.role != _userRoleFilter) return false;
      if (_userSearch.isNotEmpty) {
        final q = _userSearch.toLowerCase();
        return u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q);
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
                  onChanged: (v) => setState(() => _userSearch = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search name or email...',
                    prefixIcon: Icon(Icons.search_rounded, size: 19),
                    isDense: true,
                  ),
                ),
              ),
              ...['ALL', 'COMPANY_ADMIN', 'MANAGER', 'WORKER', 'CUSTOMER', 'SUPER_ADMIN'].map(
                (r) => ChoiceChip(
                  label: Text(r.replaceAll('_', ' ')),
                  selected: _userRoleFilter == r,
                  onSelected: (_) => setState(() => _userRoleFilter = r),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.people_outline_rounded,
              title: 'No Users Match Filter',
              message: 'Try selecting ALL roles or clearing the search box.',
            )
          else
            Column(
              children: filtered.map((u) {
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
                              '${u.email}${u.companyId != null ? ' • Company #${u.companyId}' : ''}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (u.status != 'APPROVED')
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                            onPressed: () => _approveUser(u),
                            child: const Text('Approve'),
                          ),
                        ),
                      if (u.role != 'SUPER_ADMIN')
                        IconButton(
                          tooltip: 'Delete User',
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                          onPressed: () => _deleteUser(u),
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
          children: ['ALL', 'ACTIVE', 'OVERDUE', 'PRE_BOOKED', 'COMPLETED', 'CANCELLED'].map(
              (st) => ChoiceChip(
                label: Text(st.replaceAll('_', ' ')),
                selected: _bookingStatusFilter == st,
                onSelected: (_) => setState(() => _bookingStatusFilter = st),
              ),
            ).toList(),
          ),
          const SizedBox(height: 18),
          if (filtered.isEmpty)
            const EmptyStateWidget(
              icon: Icons.local_parking_outlined,
              title: 'No Global Bookings Found',
              message: 'No bookings match the selected status filter.',
            )
          else
            Column(
              children: filtered.map((b) {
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
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('Booking #${b.id}', style: AppTypography.titleMedium),
                                Text('• ${b.vehicleNumber} (${b.vehicleType})', style: AppTypography.bodyMedium),
                                StatusBadge(status: b.status),
                                StatusBadge(status: b.paymentStatus),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Company #${b.companyId} • Slot #${b.slotId} • ${AppFormatters.dateTime(b.entryTime)}',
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

  Widget _buildRevenueTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Per-Company Commission & Settlement Breakdown',
            subtitle: '1% platform fee calculation across every registered parking company.',
          ),
          const SizedBox(height: 14),
          if (_companyBreakdown.isEmpty)
            const EmptyStateWidget(
              icon: Icons.bar_chart_outlined,
              title: 'No Tenant Financial Breakdown Available',
              message: 'Financial breakdown data will appear once companies process verified transactions.',
            )
          else
            Column(
              children: _companyBreakdown.map((item) {
                final gross = double.tryParse(item['grossIncome']?.toString() ?? '') ?? 0.0;
                final comm = double.tryParse(item['platformCommission1Percent']?.toString() ?? '') ?? 0.0;
                final net = double.tryParse(item['companyNetIncome']?.toString() ?? '') ?? 0.0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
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
                                Text(item['companyName']?.toString() ?? 'Company', style: AppTypography.titleMedium),
                                const SizedBox(width: 8),
                                StatusBadge(status: item['status']?.toString() ?? 'APPROVED'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Gross: ${AppFormatters.currency(gross)} • 1% Commission: ${AppFormatters.currency(comm)} • Net Payout: ${AppFormatters.currency(net)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.currency(comm),
                        style: AppTypography.headlineMedium.copyWith(color: AppColors.secondary),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Global Payment Transactions (${_transactions.length})',
            subtitle: 'Platform-wide ledger of verified payments and refunds.',
          ),
          const SizedBox(height: 12),
          if (_transactions.isEmpty)
            const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Transactions Recorded',
              message: 'Global payment transactions will appear here.',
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
                              'Company #${tx.companyId ?? '—'} • ${tx.paymentMethod} • Commission: ${AppFormatters.currency(tx.platformCommission)}',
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
