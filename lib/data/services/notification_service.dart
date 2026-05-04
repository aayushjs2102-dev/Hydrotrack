import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import '../models/notification_model.dart';
import '../models/models.dart';
import '../repositories/notification_repository.dart';
import '../repositories/repositories.dart';

/// Handles local push notifications and in-app notification creation.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final NotificationRepository _repo = NotificationRepository();
  bool _initialized = false;

  // ─────────────────────────────────────────────
  // Initialization
  // ─────────────────────────────────────────────

  /// Initialize the notification plugin and timezone data.
  Future<void> init() async {
    if (_initialized) return;

    // Initialize timezone
    _initTimeZone();

    // Android settings
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_hydro',
    );

    // iOS settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    _initialized = true;
  }

  /// Ensures notifications are permitted on the current platform.
  /// Returns true if notifications are enabled/granted.
  Future<bool> ensurePermissions() async {
    await init();

    final androidPlugin =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    if (androidPlugin != null) {
      var enabled = await androidPlugin.areNotificationsEnabled();
      if (enabled == false) {
        await androidPlugin.requestNotificationsPermission();
        enabled = await androidPlugin.areNotificationsEnabled();
      }
      if (enabled != false) {
        await androidPlugin.requestExactAlarmsPermission();
      }
      // Some devices can report null here; proceed optimistically.
      return enabled ?? true;
    }

    final iosPlugin =
        _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
    if (iosPlugin != null) {
      return await iosPlugin.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    return true;
  }

  void _onNotificationTap(NotificationResponse response) {
    // Navigation handled by the app — notification tap opens the app
    debugPrint('Notification tapped: ${response.payload}');
  }

  // ─────────────────────────────────────────────
  // Notification Channels
  // ─────────────────────────────────────────────

  static const _reminderChannel = AndroidNotificationDetails(
    'hydration_reminders',
    'Hydration Reminders',
    channelDescription: 'Periodic reminders to drink water',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@drawable/ic_stat_hydro',
  );

  static const _goalChannel = AndroidNotificationDetails(
    'goal_alerts',
    'Goal Alerts',
    channelDescription: 'Notifications when you reach your hydration goal',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@drawable/ic_stat_hydro',
  );

  static const _streakChannel = AndroidNotificationDetails(
    'streak_milestones',
    'Streak Milestones',
    channelDescription: 'Notifications for hydration streak achievements',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    icon: '@drawable/ic_stat_hydro',
  );

  static const _insightChannel = AndroidNotificationDetails(
    'daily_insights',
    'Daily Insights',
    channelDescription: 'Daily hydration summaries and tips',
    importance: Importance.low,
    priority: Priority.low,
    icon: '@drawable/ic_stat_hydro',
  );

  // ─────────────────────────────────────────────
  // Schedule Hydration Reminders
  // ─────────────────────────────────────────────

  /// Schedule all enabled reminders as recurring daily notifications.
  /// Call this whenever reminders are added, toggled, or deleted.
  Future<void> scheduleHydrationReminders(
    List<ReminderConfig> enabledReminders,
  ) async {
    await init();
    final notificationsEnabled = await ensurePermissions();
    if (!notificationsEnabled) return;
    final androidPlugin =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    final canUseExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;
    final scheduleMode =
        canUseExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle;

    // Cancel all existing reminder notifications first
    await cancelAllReminders();

    for (final reminder in enabledReminders) {
      if (!reminder.isEnabled || reminder.id == null) continue;
      final timeStr = reminder.timeOfDay; // "HH:mm"
      final parts = timeStr.split(':');
      if (parts.length != 2) continue;
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      await _plugin.zonedSchedule(
        reminder.id!,
        '💧 Time to Hydrate!',
        'Stay on track — grab a glass of water!',
        _nextInstanceOfTime(hour, minute),
        const NotificationDetails(
          android: _reminderChannel,
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'reminder_${reminder.id}',
      );
    }
  }

  /// Rebuild reminder schedules from persisted reminder configs in SQLite.
  Future<void> syncHydrationRemindersFromStorage() async {
    final reminderRepo = ReminderRepository();
    final all = await reminderRepo.getAll();
    final enabled = all.where((r) => r.isEnabled).toList();
    await scheduleHydrationReminders(enabled);
  }

  /// Cancel all scheduled reminder notifications.
  Future<void> cancelAllReminders() async {
    await init();
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      final payload = request.payload ?? '';
      if (payload.startsWith('reminder_')) {
        await _plugin.cancel(request.id);
      }
    }
  }

  /// Calculate the next occurrence of a given time today or tomorrow.
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  // ─────────────────────────────────────────────
  // Goal Reached Notification
  // ─────────────────────────────────────────────

  /// Check if the daily goal was just reached and send a notification.
  /// Call this after every water intake log.
  Future<void> checkAndNotifyGoal({
    required double currentIntakeMl,
    required double goalMl,
    required double previousIntakeMl,
  }) async {
    await init();

    // Only fire once: when intake crosses from below to at/above goal
    if (previousIntakeMl < goalMl && currentIntakeMl >= goalMl) {
      const title = '🎯 Goal Reached!';
      final message =
          'Amazing! You\'ve hit your ${goalMl.toInt()}ml hydration goal today!';

      // Show push notification
      await _plugin.show(
        _generateId(),
        title,
        message,
        const NotificationDetails(android: _goalChannel),
        payload: 'goal_reached',
      );

      // Store in-app notification
      await _repo.insert(
        AppNotification(
          type: 'goal',
          title: title,
          message: message,
          createdAt: DateTime.now(),
          metadata: {
            'intakeMl': currentIntakeMl.toStringAsFixed(0),
            'goalMl': goalMl.toStringAsFixed(0),
          },
        ),
      );
    }
  }

  // ─────────────────────────────────────────────
  // Streak Notifications
  // ─────────────────────────────────────────────

  /// Check if the user hit a streak milestone and send a notification.
  Future<void> checkAndNotifyStreak({required int streakDays}) async {
    await init();

    const milestones = [3, 7, 14, 21, 30, 50, 100];
    if (!milestones.contains(streakDays)) return;

    final title = '🔥 $streakDays-Day Streak!';
    final message =
        streakDays >= 30
            ? 'Incredible dedication! $streakDays days of consistent hydration!'
            : 'You\'re on a $streakDays-day hydration streak! Keep it up!';

    await _plugin.show(
      _generateId(),
      title,
      message,
      const NotificationDetails(android: _streakChannel),
      payload: 'streak_$streakDays',
    );

    await _repo.insert(
      AppNotification(
        type: 'streak',
        title: title,
        message: message,
        createdAt: DateTime.now(),
        metadata: {'streakDays': '$streakDays'},
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Daily Summary (Insight)
  // ─────────────────────────────────────────────

  /// Send a daily summary notification. Call at end of day or app open.
  Future<void> sendDailySummary({
    required double totalMl,
    required double goalMl,
    required int logCount,
  }) async {
    await init();

    final percent = goalMl > 0 ? ((totalMl / goalMl) * 100).toInt() : 0;
    final title = '📊 Daily Summary';
    final message =
        totalMl >= goalMl
            ? 'Great job! You drank ${totalMl.toInt()}ml today ($percent% of goal) across $logCount logs.'
            : 'You drank ${totalMl.toInt()}ml today ($percent% of your ${goalMl.toInt()}ml goal). Try again tomorrow!';

    // Push notification for daily summary
    await _plugin.show(
      _generateId(),
      title,
      message,
      const NotificationDetails(android: _insightChannel),
      payload: 'daily_summary',
    );

    await _repo.insert(
      AppNotification(
        type: 'insight',
        title: title,
        message: message,
        createdAt: DateTime.now(),
        metadata: {
          'totalMl': totalMl.toStringAsFixed(0),
          'goalMl': goalMl.toStringAsFixed(0),
          'percent': '$percent',
        },
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Hydration Tip
  // ─────────────────────────────────────────────

  /// Store a random hydration tip as an in-app notification.
  Future<void> sendHydrationTip() async {
    await init();

    const tips = [
      'Drinking water before meals can help with digestion and nutrient absorption.',
      'Keep a water bottle at your desk — you\'re more likely to drink when it\'s visible.',
      'Try adding a slice of lemon or cucumber for a refreshing twist!',
      'Your body often confuses thirst with hunger. Try water first!',
      'Cold water can boost your metabolism slightly after drinking.',
      'Herbal teas count towards your hydration goal too!',
      'Drinking water first thing in the morning kickstarts your metabolism.',
    ];

    final tip = tips[Random().nextInt(tips.length)];

    await _repo.insert(
      AppNotification(
        type: 'insight',
        title: '💡 Hydration Tip',
        message: tip,
        createdAt: DateTime.now(),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────

  /// Generate a unique notification ID from timestamp.
  int _generateId() => DateTime.now().millisecondsSinceEpoch.remainder(100000);

  void _initTimeZone() {
    tz_data.initializeTimeZones();

    final abbreviation = DateTime.now().timeZoneName;
    final mappedName =
        _timezoneAbbreviationToIana[abbreviation] ?? abbreviation;
    try {
      tz.setLocalLocation(tz.getLocation(mappedName));
      return;
    } catch (_) {
      // Fall through to offset-based fallback.
    }

    final offsetHours = DateTime.now().timeZoneOffset.inHours;
    if (offsetHours >= -14 && offsetHours <= 12) {
      final sign = offsetHours >= 0 ? '-' : '+';
      final gmtLocation = 'Etc/GMT$sign${offsetHours.abs()}';
      try {
        tz.setLocalLocation(tz.getLocation(gmtLocation));
        return;
      } catch (_) {
        // Fall through to UTC.
      }
    }

    tz.setLocalLocation(tz.getLocation('UTC'));
  }

  static const Map<String, String> _timezoneAbbreviationToIana = {
    'UTC': 'UTC',
    'GMT': 'Etc/UTC',
    'EST': 'America/New_York',
    'EDT': 'America/New_York',
    'CST': 'America/Chicago',
    'CDT': 'America/Chicago',
    'MST': 'America/Denver',
    'MDT': 'America/Denver',
    'PST': 'America/Los_Angeles',
    'PDT': 'America/Los_Angeles',
    'AKST': 'America/Anchorage',
    'AKDT': 'America/Anchorage',
    'HST': 'Pacific/Honolulu',
  };
}
