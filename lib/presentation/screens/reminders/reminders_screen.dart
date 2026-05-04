import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../../../data/services/notification_service.dart';
import '../../providers/providers.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: ClipOval(
                            child: Image.asset(
                              kAppIconAssetPath,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'HydroTrack',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'SCHEDULING',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Reminders',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ],
                ),
              ),
            ),

            // Info card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(25),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_active,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Stay on Track',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Set up reminders to help you meet your daily hydration goals.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Reminders list
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Text(
                  'Active Reminders',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            reminders.when(
              data: (reminderList) {
                if (reminderList.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.notifications_off_outlined,
                            size: 48,
                            color: AppColors.outlineVariant.withAlpha(100),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No reminders yet',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: AppColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap + to add your first reminder',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: reminderList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final reminder = reminderList[index];
                      return _ReminderCard(reminder: reminder, ref: ref);
                    },
                  ),
                );
              },
              loading:
                  () => const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  ),
              error: (_, __) => const SliverToBoxAdapter(child: Text('Error')),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddReminder(context, ref),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddReminder(BuildContext context, WidgetRef ref) async {
    final permissionGranted = await NotificationService().ensurePermissions();
    if (!context.mounted) return;
    if (!permissionGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are disabled. Enable them in system settings to receive reminders.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;

    final repo = ref.read(reminderRepositoryProvider);
    await repo.insert(
      ReminderConfig(
        timeOfDay:
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
        daysOfWeek: [1, 2, 3, 4, 5, 6, 7],
        createdAt: DateTime.now(),
      ),
    );
    ref.invalidate(remindersProvider);

    // Sync scheduled push notifications
    await _syncReminders(ref);
  }

  /// Re-schedule all enabled reminders as push notifications.
  Future<void> _syncReminders(WidgetRef ref) async {
    final repo = ref.read(reminderRepositoryProvider);
    final all = await repo.getAll();
    final enabled = all.where((r) => r.isEnabled).toList();
    await NotificationService().scheduleHydrationReminders(enabled);
  }
}

/// Standalone sync helper for use in _ReminderCard.
Future<void> _syncRemindersFromRef(WidgetRef ref) async {
  final repo = ref.read(reminderRepositoryProvider);
  final all = await repo.getAll();
  final enabled = all.where((r) => r.isEnabled).toList();
  await NotificationService().scheduleHydrationReminders(enabled);
}

class _ReminderCard extends StatelessWidget {
  final ReminderConfig reminder;
  final WidgetRef ref;

  const _ReminderCard({required this.reminder, required this.ref});

  @override
  Widget build(BuildContext context) {
    final parts = reminder.timeOfDay.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final tod = TimeOfDay(hour: hour, minute: minute);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color:
                  reminder.isEnabled
                      ? AppColors.primary.withAlpha(25)
                      : AppColors.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(
              reminder.isEnabled ? Icons.alarm_on : Icons.alarm_off,
              color:
                  reminder.isEnabled
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tod.format(context),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  reminder.daysOfWeek.length == 7
                      ? 'Every day'
                      : '${reminder.daysOfWeek.length} days/week',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Switch(
            value: reminder.isEnabled,
            onChanged: (value) async {
              final repo = ref.read(reminderRepositoryProvider);
              await repo.toggleEnabled(reminder.id!, value);
              ref.invalidate(remindersProvider);
              await _syncRemindersFromRef(ref);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: () async {
              final repo = ref.read(reminderRepositoryProvider);
              await repo.delete(reminder.id!);
              ref.invalidate(remindersProvider);
              await _syncRemindersFromRef(ref);
            },
          ),
        ],
      ),
    );
  }
}
