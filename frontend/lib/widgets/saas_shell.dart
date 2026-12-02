
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/user/user_dashboard.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'brand_logo.dart';

class NavDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int? badgeCount;

  const NavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount,
  });
}

class SaasShell extends StatefulWidget {
  final String pageTitle;
  final String? pageSubtitle;
  final List<NavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback? onRefresh;
  final List<Widget>? headerActions;
  final Widget body;
  final bool showAdminView;
  final VoidCallback? onAdminViewToggle;

  const SaasShell({
    super.key,
    required this.pageTitle,
    this.pageSubtitle,
    required this.destinations,
    required this.currentIndex,
    required this.onSelectIndex,
    this.onRefresh,
    this.headerActions,
    required this.body,
    this.showAdminView = true,
    this.onAdminViewToggle,
  });

  @override
  State<SaasShell> createState() => _SaasShellState();
}

class _SaasShellState extends State<SaasShell> {
  bool _collapsed = false;
  late bool _showAdminView;

  bool get _canSwitchView {
    final role = context.read<AuthProvider>().role;
    return role == 'COMPANY_ADMIN' || role == 'MANAGER';
  }

  @override
  void initState() {
    super.initState();
    _showAdminView = widget.showAdminView;
  }

  void _toggleAdminView() {
    if (!_canSwitchView) return;

    setState(() {
      _showAdminView = !_showAdminView;
    });

    widget.onAdminViewToggle?.call();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    final canSwitch = _canSwitchView;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _collapsed ? 78 : 256,
              decoration: const BoxDecoration(
                color: AppColors.sidebar,
                border: Border(
                  right: BorderSide(color: AppColors.border),
                ),
              ),
              child: _SidebarContent(
                collapsed: _collapsed,
                destinations: widget.destinations,
                currentIndex: widget.currentIndex,
                onSelectIndex: widget.onSelectIndex,
                onToggleCollapse: () {
                  setState(() => _collapsed = !_collapsed);
                },
                onLogout: () => auth.logout(),
                showAdminView: _showAdminView,
                onAdminViewToggle: canSwitch ? _toggleAdminView : null,
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  _TopHeaderBar(
                    title: widget.pageTitle,
                    subtitle: widget.pageSubtitle,
                    onRefresh: widget.onRefresh,
                    actions: widget.headerActions,
                    userName: user?.name ?? 'User',
                    userRole: user?.roleDisplayName ?? auth.role,
                    showAdminView: _showAdminView,
                    onAdminViewToggle:
                        canSwitch ? _toggleAdminView : null,
                  ),
                  Expanded(
                    child: (!canSwitch || _showAdminView)
                        ? widget.body
                        : const UserDashboard(embedded: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final mobileNavItems = widget.destinations.take(4).toList();

    final safeBottomIndex =
        widget.currentIndex < mobileNavItems.length
            ? widget.currentIndex
            : 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.pageTitle, style: AppTypography.titleMedium),
            if (widget.pageSubtitle != null)
              Text(widget.pageSubtitle!, style: AppTypography.bodySmall),
          ],
        ),
        actions: [
          if (widget.headerActions != null) ...widget.headerActions!,
          if (widget.onRefresh != null)
            IconButton(
              tooltip: 'Refresh Data',
              icon: const Icon(Icons.refresh_rounded, size: 20),
              onPressed: widget.onRefresh,
            ),
          const SizedBox(width: 4),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      drawer: Drawer(
        backgroundColor: AppColors.sidebar,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        child: SafeArea(
          child: _SidebarContent(
            collapsed: false,
            destinations: widget.destinations,
            currentIndex: widget.currentIndex,
            onSelectIndex: (idx) {
              Navigator.pop(context);
              widget.onSelectIndex(idx);
            },
            onLogout: () {
              Navigator.pop(context);
              auth.logout();
            },
            showAdminView: _showAdminView,
            onAdminViewToggle:
                canSwitch ? _toggleAdminView : null,
          ),
        ),
      ),
      body: (!canSwitch || _showAdminView)
          ? widget.body
          : const UserDashboard(embedded: true),
      bottomNavigationBar: mobileNavItems.length >= 2
          ? Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.border),
                ),
              ),
              child: NavigationBar(
                height: 64,
                backgroundColor: AppColors.surface,
                indicatorColor:
                    AppColors.primary.withValues(alpha: 0.18),
                selectedIndex: safeBottomIndex,
                onDestinationSelected: widget.onSelectIndex,
                labelBehavior:
                    NavigationDestinationLabelBehavior.alwaysShow,
                destinations: mobileNavItems
                    .map(
                      (d) => NavigationDestination(
                        icon: Icon(
                          d.icon,
                          color: AppColors.textSecondary,
                          size: 21,
                        ),
                        selectedIcon: Icon(
                          d.selectedIcon,
                          color: AppColors.primary,
                          size: 21,
                        ),
                        label: d.label,
                      ),
                    )
                    .toList(),
              ),
            )
          : null,
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onRefresh;
  final List<Widget>? actions;
  final String userName;
  final String userRole;
  final bool showAdminView;
  final VoidCallback? onAdminViewToggle;

  const _TopHeaderBar({
    required this.title,
    this.subtitle,
    this.onRefresh,
    this.actions,
    required this.userName,
    required this.userRole,
    this.showAdminView = true,
    this.onAdminViewToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.headlineMedium),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(subtitle!, style: AppTypography.bodySmall),
              ],
            ),
          ),
          if (actions != null) ...actions!,
          if (onRefresh != null) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Refresh'),
            ),
          ],
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor:
                      AppColors.primary.withValues(alpha: 0.2),
                  child: Text(
                    userName.isNotEmpty
                        ? userName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      userRole,
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onAdminViewToggle != null) ...[
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Switch View'),
                  content: Text(
                    showAdminView
                        ? 'Switch to User View to see the customer dashboard?'
                        : 'Switch back to Admin View?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        onAdminViewToggle?.call();
                        Navigator.pop(context);
                      },
                      child: Text(
                        showAdminView
                            ? 'Switch to User View'
                            : 'Switch to Admin View',
                      ),
                    ),
                  ],
                ),
              ),
              child: Icon(
                showAdminView
                    ? Icons.person_outline_rounded
                    : Icons.admin_panel_settings_outlined,
                size: 18,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  final bool collapsed;
  final List<NavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback? onToggleCollapse;
  final VoidCallback onLogout;
  final bool showAdminView;
  final VoidCallback? onAdminViewToggle;

  const _SidebarContent({
    required this.collapsed,
    required this.destinations,
    required this.currentIndex,
    required this.onSelectIndex,
    this.onToggleCollapse,
    required this.onLogout,
    this.showAdminView = true,
    this.onAdminViewToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 68,
          padding: EdgeInsets.symmetric(
            horizontal: collapsed ? 14 : 18,
          ),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.border),
            ),
          ),
          child: Row(
            mainAxisAlignment: collapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.spaceBetween,
            children: [
              ParkSphereLogo(compact: collapsed, iconSize: 34),
              if (onToggleCollapse != null && !collapsed)
                IconButton(
                  tooltip: 'Collapse Sidebar',
                  onPressed: onToggleCollapse,
                  icon: const Icon(
                    Icons.keyboard_double_arrow_left_rounded,
                    size: 19,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (onToggleCollapse != null && collapsed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: IconButton(
              tooltip: 'Expand Sidebar',
              onPressed: onToggleCollapse,
              icon: const Icon(
                Icons.keyboard_double_arrow_right_rounded,
                size: 19,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            itemCount: destinations.length,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final item = destinations[index];
              final selected = index == currentIndex;

              return Material(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelectIndex(index),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: collapsed ? 0 : 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.35)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: collapsed
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        Icon(
                          selected ? item.selectedIcon : item.icon,
                          size: 20,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        if (!collapsed) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (item.badgeCount != null &&
                              item.badgeCount! > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${item.badgeCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: AppColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onLogout,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: collapsed ? 0 : 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: collapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.logout_rounded,
                      size: 19,
                      color: AppColors.error,
                    ),
                    if (!collapsed) ...[
                      const SizedBox(width: 12),
                      const Text(
                        'Sign Out',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onAdminViewToggle != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            child: Material(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Switch View'),
                    content: Text(
                      showAdminView
                          ? 'Switch to User View to see the customer dashboard?'
                          : 'Switch back to Admin View?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          onAdminViewToggle?.call();
                          Navigator.pop(context);
                        },
                        child: Text(
                          showAdminView
                              ? 'Switch to User View'
                              : 'Switch to Admin View',
                        ),
                      ),
                    ],
                  ),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: collapsed ? 0 : 12,
                    vertical: 11,
                  ),
                  child: Row(
                    mainAxisAlignment: collapsed
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      Icon(
                        showAdminView
                            ? Icons.person_outline_rounded
                            : Icons.admin_panel_settings_outlined,
                        size: 19,
                        color: AppColors.primary,
                      ),
                      if (!collapsed) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            showAdminView
                                ? 'User View'
                                : 'Admin View',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
