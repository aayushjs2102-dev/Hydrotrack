import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/models/models.dart';
import '../../data/models/notification_model.dart';
import '../../data/services/notification_service.dart';
import '../../core/constants/constants.dart';
import '../../core/utils/date_helpers.dart';

// ── Repository Providers ──
final waterLogRepositoryProvider = Provider<WaterLogRepository>(
  (ref) => WaterLogRepository(),
);

final dailyGoalRepositoryProvider = Provider<DailyGoalRepository>(
  (ref) => DailyGoalRepository(),
);

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepository(),
);

final userProfileRepositoryProvider = Provider<UserProfileRepository>(
  (ref) => UserProfileRepository(),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

// ── Notification State ──
final _notifRefreshProvider = StateProvider<int>((ref) => 0);

final unreadNotificationCountProvider = FutureProvider<int>((ref) async {
  ref.watch(_notifRefreshProvider);
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.unreadCount();
});

final allNotificationsProvider =
    FutureProvider<List<AppNotification>>((ref) async {
  ref.watch(_notifRefreshProvider);
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.getAll();
});

// ── UI State Providers ──
final selectedDateProvider = StateProvider<DateTime>(
  (ref) => DateHelpers.startOfDay(DateTime.now()),
);

final selectedMonthProvider = StateProvider<DateTime>(
  (ref) => DateTime(DateTime.now().year, DateTime.now().month),
);

final unitPreferenceProvider = StateProvider<UnitType>(
  (ref) => UnitType.ml,
);

final themeProvider = StateProvider<ThemeMode>(
  (ref) => ThemeMode.system,
);

// ── Data Providers ──
final currentGoalProvider = FutureProvider<double>((ref) async {
  final repo = ref.watch(dailyGoalRepositoryProvider);
  return repo.getCurrentGoal();
});

final userProfileProvider = FutureProvider<UserProfile>((ref) async {
  final repo = ref.watch(userProfileRepositoryProvider);
  return repo.getProfile();
});

// Track refreshes
final _logsRefreshProvider = StateProvider<int>((ref) => 0);

final todayLogsProvider = FutureProvider<List<WaterLog>>((ref) async {
  ref.watch(_logsRefreshProvider);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getLogsForDate(DateTime.now());
});

final dailyIntakeProvider = FutureProvider<double>((ref) async {
  ref.watch(_logsRefreshProvider);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getTotalForDate(DateTime.now());
});

final selectedDateLogsProvider = FutureProvider<List<WaterLog>>((ref) async {
  ref.watch(_logsRefreshProvider);
  final date = ref.watch(selectedDateProvider);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getLogsForDate(date);
});

final selectedDateTotalProvider = FutureProvider<double>((ref) async {
  ref.watch(_logsRefreshProvider);
  final date = ref.watch(selectedDateProvider);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getTotalForDate(date);
});

final hourlyBreakdownProvider = FutureProvider<Map<int, double>>((ref) async {
  ref.watch(_logsRefreshProvider);
  final date = ref.watch(selectedDateProvider);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getHourlyBreakdown(date);
});

final beverageBreakdownProvider =
    FutureProvider<Map<BeverageType, double>>((ref) async {
  ref.watch(_logsRefreshProvider);
  final date = ref.watch(selectedDateProvider);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getBeverageBreakdown(date);
});

final weeklyTotalsProvider =
    FutureProvider<Map<DateTime, double>>((ref) async {
  ref.watch(_logsRefreshProvider);
  final date = ref.watch(selectedDateProvider);
  final start = DateHelpers.startOfWeek(date);
  final end = DateHelpers.endOfWeek(date);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getDailyTotals(start, end);
});

final monthlyTotalsProvider =
    FutureProvider<Map<DateTime, double>>((ref) async {
  ref.watch(_logsRefreshProvider);
  final month = ref.watch(selectedMonthProvider);
  final start = DateHelpers.startOfMonth(month);
  final end = DateHelpers.endOfMonth(month);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getDailyTotals(start, end);
});

final streakProvider = FutureProvider<int>((ref) async {
  ref.watch(_logsRefreshProvider);
  final goal = await ref.watch(currentGoalProvider.future);
  final repo = ref.watch(waterLogRepositoryProvider);
  return repo.getStreak(goal);
});

final remindersProvider = FutureProvider<List<ReminderConfig>>((ref) async {
  final repo = ref.watch(reminderRepositoryProvider);
  return repo.getAll();
});

final goalCelebratedTodayProvider = StateProvider<bool>((ref) => false);

// ── Auth & Onboarding ──
final authCompleteProvider = FutureProvider<bool>((ref) async {
  // Check Firebase auth state first
  final firebaseUser = FirebaseAuth.instance.currentUser;
  if (firebaseUser != null) return true;
  // Fallback to SharedPreferences for email/password mock auth
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('auth_complete') ?? false;
});

final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(kPrefOnboardingComplete) ?? false;
});

// ── Actions ──

/// Log a water intake entry and refresh state.
Future<void> logWater(
  WidgetRef ref, {
  required double amountMl,
  required BeverageType beverageType,
  DateTime? loggedAt,
  String? note,
}) async {
  if (amountMl <= 0 || amountMl > kMaxLogAmountMl) {
    throw ArgumentError('Amount must be between 0 and $kMaxLogAmountMl ml');
  }

  final repo = ref.read(waterLogRepositoryProvider);
  final log = WaterLog(
    amountMl: amountMl,
    beverageType: beverageType,
    loggedAt: loggedAt ?? DateTime.now(),
    note: note,
  );

  await repo.insert(log);

  // Get intake before and after to check goal crossing
  final previousIntake =
      await repo.getTotalForDate(loggedAt ?? DateTime.now()) - amountMl;
  final currentIntake = previousIntake + amountMl;
  final goal = await ref.read(dailyGoalRepositoryProvider).getCurrentGoal();

  // Check goal reached
  final notifService = ref.read(notificationServiceProvider);
  await notifService.checkAndNotifyGoal(
    currentIntakeMl: currentIntake,
    goalMl: goal,
    previousIntakeMl: previousIntake,
  );

  // Check streak milestones
  final streak = await ref.read(waterLogRepositoryProvider).getStreak(goal);
  await notifService.checkAndNotifyStreak(streakDays: streak);

  ref.read(_logsRefreshProvider.notifier).state++;
  ref.read(_notifRefreshProvider.notifier).state++;
}

/// Delete a water log entry and refresh state.
Future<void> deleteLog(WidgetRef ref, int id) async {
  final repo = ref.read(waterLogRepositoryProvider);
  await repo.delete(id);
  ref.read(_logsRefreshProvider.notifier).state++;
}

/// Invalidate all data providers (e.g. after goal change).
void refreshAllData(WidgetRef ref) {
  ref.read(_logsRefreshProvider.notifier).state++;
  ref.read(_notifRefreshProvider.notifier).state++;
  ref.invalidate(currentGoalProvider);
  ref.invalidate(userProfileProvider);
  ref.invalidate(remindersProvider);
}

/// Reset user-scoped UI state and refresh account-bound data.
void resetUserScopedState(WidgetRef ref) {
  final now = DateTime.now();
  ref.read(selectedDateProvider.notifier).state = DateHelpers.startOfDay(now);
  ref.read(selectedMonthProvider.notifier).state = DateTime(now.year, now.month);
  ref.read(goalCelebratedTodayProvider.notifier).state = false;
  refreshAllData(ref);
}
