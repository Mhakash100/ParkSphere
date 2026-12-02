import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/notification_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final _scrollController = ScrollController();
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  String? _error;
  bool _showUnreadOnly = false;
  int? _userId;

  @override
  void initState() {
    super.initState();
    _userId = context.read<AuthProvider>().user?['id'] as int?;
    _loadNotifications();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadNotifications({bool refresh = false}) async {
    if (_isLoading && !refresh) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final userId = _userId ?? 0;
      final dynamic response;

      if (_showUnreadOnly) {
        response = await ApiService.getUnreadCount(userId);
      } else {
        response = await ApiService.getUserNotifications(userId);
      }

      if (response is List) {
        setState(() {
          _notifications = response
              .map((json) => NotificationModel.fromJson(json as Map<String, dynamic>))
              .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        });
      } else if (response is Map) {
        // Handle unread count response
        if (_showUnreadOnly && response['unreadCount'] != null) {
          setState(() {
            _error =
                'You have ${response['unreadCount']} unread notification(s)';
          });
        }
      }
    } on Exception catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (!refresh) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 300) {
      _loadNotifications(refresh: true);
    }
  }

  void _markAsRead(int notificationId) async {
    setState(() {
      _isLoading = true;
    });
    try {
      await ApiService.markAsRead(notificationId);
      _loadNotifications(refresh: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification marked as read'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark as read: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _markAllAsRead() async {
    setState(() {
      _isLoading = true;
    });
    try {
      await ApiService.markAllAsRead(_userId ?? 0);
      _loadNotifications(refresh: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark all as read: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _deleteNotification(int notificationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Notification'),
        content: const Text(
            'Are you sure you want to delete this notification? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isLoading = true;
    });
    try {
      await ApiService.deleteNotification(notificationId);
      _loadNotifications(refresh: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete notification: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _deleteAllNotifications() {
    for (final notif in _notifications) {
      ApiService.deleteNotification(notif.id);
    }
    _loadNotifications(refresh: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All notifications deleted'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  PopupMenuItem<String> _buildPopupMenuItem(
      BuildContext context, {required String label, required String value, required VoidCallback? onSelected}) {
    return PopupMenuItem<String>(
      value: value,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: Text(label),
      ),
      onTap: () => onSelected?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final userName = (user?['name'] ?? 'User').toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (_userId != null)
            PopupMenuButton<String>(
              tooltip: 'Notification actions',
              icon: const Icon(Icons.more_vert),
              color: AppColors.surface,
              surfaceTintColor: AppColors.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 2,
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                _buildPopupMenuItem(
                  context,
                  label: 'Mark all as read',
                  value: 'mark_all_read',
                  onSelected: _markAllAsRead,
                ),
                _buildPopupMenuItem(
                  context,
                  label: 'Delete all',
                  value: 'delete_all',
                  onSelected: _deleteAllNotifications,
                ),
              ],
              initialValue: null,
            ),
          if (_userId != null)
            IconButton(
              icon: Icon(
                _showUnreadOnly
                    ? Icons.filter_list_off
                    : Icons.filter_list,
                color: AppColors.secondary,
              ),
              tooltip: _showUnreadOnly ? 'Show all notifications' : 'Show unread only',
              onPressed: () {
                setState(() {
                  _showUnreadOnly = !_showUnreadOnly;
                });
                _loadNotifications();
              },
            ),
        ],
      ),
      body: _buildBody(userName),
    );
  }

  Widget _buildBody(String userName) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (_error != null && _notifications.isEmpty) {
      return _buildErrorState();
    }

    if (_notifications.isEmpty) {
      return _buildEmptyState(userName);
    }

    return _buildNotificationList();
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 64,
            color: AppColors.error.withValues(alpha: 0.4),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Unable to Load Notifications',
            style: AppTypography.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _error!,
            style: AppTypography.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            onPressed: _loadNotifications,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String userName) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 64,
            color: AppColors.textMuted.withValues(alpha: 0.4),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _showUnreadOnly
                ? 'No unread notifications'
                : 'No notifications yet',
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'You have not received any notifications yet.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!_showUnreadOnly)
            ElevatedButton.icon(
              onPressed: _loadNotifications,
              icon: const Icon(Icons.search),
              label: const Text('Search notifications'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(AppSpacing.md),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _notifications.length,
      itemBuilder: (context, index) {
        final notif = _notifications[index];
        return _NotificationCard(
          notification: notif,
          onMarkAsRead: () => _markAsRead(notif.id),
          onDelete: () => _deleteNotification(notif.id),
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onMarkAsRead;
  final VoidCallback onDelete;

  const _NotificationCard({
    required this.notification,
    required this.onMarkAsRead,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isUnread = !notification.isRead;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: isUnread ? 2 : 1,
      color: isUnread ? AppColors.surfaceElevated : AppColors.background,
      child: InkWell(
        onTap: () => onMarkAsRead(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Read/unread indicator circle
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isUnread ? AppColors.primary : AppColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Expanded title and message area
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isUnread ? AppColors.primary : AppColors.textSecondary,
                              decoration: isUnread ? TextDecoration.none : TextDecoration.lineThrough,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isUnread)
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints:
                                const BoxConstraints(maxWidth: 36, minWidth: 24),
                            child: Text(
                              'new',
                              style: const TextStyle(
                                color: AppColors.background,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 12,
                        color: isUnread
                            ? AppColors.textPrimary
                            : AppColors.textMuted.withValues(alpha: 0.7),
                        height: 1.3,
                        decoration: isUnread
                            ? TextDecoration.none
                            : TextDecoration.lineThrough,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Timestamp
              Text(
                _formatDate(notification.createdAt),
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textMuted.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'just now';
    }
  }
}