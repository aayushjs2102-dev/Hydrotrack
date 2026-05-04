import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/notification_model.dart';
import '../../providers/providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(allNotificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new,
                              size: 20, color: AppColors.primary),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () async {
                            final repo =
                                ref.read(notificationRepositoryProvider);
                            await repo.markAllRead();
                            ref.invalidate(allNotificationsProvider);
                            ref.invalidate(unreadNotificationCountProvider);
                          },
                          icon: const Icon(Icons.done_all, size: 18),
                          label: const Text('Mark All Read'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('ACTIVITY',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              letterSpacing: 1.5,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            )),
                    Text('Notifications',
                        style: Theme.of(context).textTheme.headlineLarge),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // ── Notification List ──
            notificationsAsync.when(
              data: (notifications) {
                if (notifications.isEmpty) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_none,
                              size: 64,
                              color: AppColors.outlineVariant.withAlpha(100)),
                          const SizedBox(height: 16),
                          Text('No notifications yet',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                      color: AppColors.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text('Your hydration updates will appear here',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: notifications.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final notif = notifications[index];
                      return Dismissible(
                        key: ValueKey(notif.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: AppColors.error.withAlpha(25),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: AppColors.error),
                        ),
                        onDismissed: (_) async {
                          final repo =
                              ref.read(notificationRepositoryProvider);
                          await repo.delete(notif.id!);
                          ref.invalidate(allNotificationsProvider);
                          ref.invalidate(unreadNotificationCountProvider);
                        },
                        child: _NotificationCard(
                          notification: notif,
                          onTap: () async {
                            if (!notif.isRead) {
                              final repo =
                                  ref.read(notificationRepositoryProvider);
                              await repo.markRead(notif.id!);
                              ref.invalidate(allNotificationsProvider);
                              ref.invalidate(unreadNotificationCountProvider);
                            }
                          },
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const SliverFillRemaining(
                child: Center(child: Text('Error loading notifications')),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

// ── Notification Card ──

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: notification.isRead
              ? AppColors.surfaceContainerLowest
              : AppColors.primary.withAlpha(8),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: notification.isRead
              ? null
              : Border.all(color: AppColors.primary.withAlpha(30), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _iconColor.withAlpha(25),
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, color: _iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: notification.isRead
                                        ? FontWeight.w500
                                        : FontWeight.w700,
                                  ),
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatTime(notification.createdAt),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.outlineVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData get _icon {
    switch (notification.type) {
      case 'goal':
        return Icons.emoji_events;
      case 'streak':
        return Icons.local_fire_department;
      case 'insight':
        return Icons.insights;
      case 'reminder':
      default:
        return Icons.water_drop;
    }
  }

  Color get _iconColor {
    switch (notification.type) {
      case 'goal':
        return AppColors.secondary;
      case 'streak':
        return AppColors.tertiary;
      case 'insight':
        return AppColors.primary;
      case 'reminder':
      default:
        return AppColors.primary;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
