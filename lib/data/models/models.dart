import '../../core/constants/constants.dart';

/// Water intake log entry.
class WaterLog {
  final int? id;
  final double amountMl;
  final BeverageType beverageType;
  final DateTime loggedAt;
  final String? note;
  final bool synced;

  const WaterLog({
    this.id,
    required this.amountMl,
    required this.beverageType,
    required this.loggedAt,
    this.note,
    this.synced = false,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'amount_ml': amountMl,
        'beverage_type': beverageType.name,
        'logged_at': loggedAt.toIso8601String(),
        'note': note,
        'synced': synced ? 1 : 0,
      };

  factory WaterLog.fromMap(Map<String, dynamic> map) => WaterLog(
        id: map['id'] as int?,
        amountMl: (map['amount_ml'] as num).toDouble(),
        beverageType: BeverageType.values.firstWhere(
          (e) => e.name == map['beverage_type'],
          orElse: () => BeverageType.water,
        ),
        loggedAt: DateTime.parse(map['logged_at'] as String),
        note: map['note'] as String?,
        synced: (map['synced'] as int? ?? 0) == 1,
      );

  WaterLog copyWith({
    int? id,
    double? amountMl,
    BeverageType? beverageType,
    DateTime? loggedAt,
    String? note,
    bool? synced,
  }) =>
      WaterLog(
        id: id ?? this.id,
        amountMl: amountMl ?? this.amountMl,
        beverageType: beverageType ?? this.beverageType,
        loggedAt: loggedAt ?? this.loggedAt,
        note: note ?? this.note,
        synced: synced ?? this.synced,
      );
}

/// Daily water intake goal.
class DailyGoal {
  final int? id;
  final double goalMl;
  final DateTime effectiveFrom;

  const DailyGoal({
    this.id,
    required this.goalMl,
    required this.effectiveFrom,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'goal_ml': goalMl,
        'effective_from': effectiveFrom.toIso8601String().split('T').first,
      };

  factory DailyGoal.fromMap(Map<String, dynamic> map) => DailyGoal(
        id: map['id'] as int?,
        goalMl: (map['goal_ml'] as num).toDouble(),
        effectiveFrom: DateTime.parse(map['effective_from'] as String),
      );
}

/// Reminder configuration.
class ReminderConfig {
  final int? id;
  final String timeOfDay; // HH:mm
  final List<int> daysOfWeek; // 1=Mon, 7=Sun
  final bool isEnabled;
  final DateTime createdAt;
  final String? label;

  const ReminderConfig({
    this.id,
    required this.timeOfDay,
    required this.daysOfWeek,
    this.isEnabled = true,
    required this.createdAt,
    this.label,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'time_of_day': timeOfDay,
        'days_of_week': daysOfWeek.join(','),
        'is_enabled': isEnabled ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory ReminderConfig.fromMap(Map<String, dynamic> map) => ReminderConfig(
        id: map['id'] as int?,
        timeOfDay: map['time_of_day'] as String,
        daysOfWeek: (map['days_of_week'] as String)
            .split(',')
            .map((e) => int.parse(e.trim()))
            .toList(),
        isEnabled: (map['is_enabled'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  ReminderConfig copyWith({
    int? id,
    String? timeOfDay,
    List<int>? daysOfWeek,
    bool? isEnabled,
    DateTime? createdAt,
    String? label,
  }) =>
      ReminderConfig(
        id: id ?? this.id,
        timeOfDay: timeOfDay ?? this.timeOfDay,
        daysOfWeek: daysOfWeek ?? this.daysOfWeek,
        isEnabled: isEnabled ?? this.isEnabled,
        createdAt: createdAt ?? this.createdAt,
        label: label ?? this.label,
      );
}

/// User profile.
class UserProfile {
  final int id;
  final String? name;
  final double? weightKg;
  final String? activityLevel;
  final String unitPreference; // 'ml' or 'oz'
  final String themePreference; // 'light', 'dark', 'system'

  const UserProfile({
    this.id = 1,
    this.name,
    this.weightKg,
    this.activityLevel,
    this.unitPreference = 'ml',
    this.themePreference = 'system',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'weight_kg': weightKg,
        'activity_level': activityLevel,
        'unit_preference': unitPreference,
        'theme_preference': themePreference,
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as int? ?? 1,
        name: map['name'] as String?,
        weightKg: (map['weight_kg'] as num?)?.toDouble(),
        activityLevel: map['activity_level'] as String?,
        unitPreference: map['unit_preference'] as String? ?? 'ml',
        themePreference: map['theme_preference'] as String? ?? 'system',
      );

  bool get usesOz => unitPreference == 'oz';

  UserProfile copyWith({
    String? name,
    double? weightKg,
    String? activityLevel,
    String? unitPreference,
    String? themePreference,
  }) =>
      UserProfile(
        id: id,
        name: name ?? this.name,
        weightKg: weightKg ?? this.weightKg,
        activityLevel: activityLevel ?? this.activityLevel,
        unitPreference: unitPreference ?? this.unitPreference,
        themePreference: themePreference ?? this.themePreference,
      );
}

/// Stats for a single day.
class DailyStats {
  final DateTime date;
  final double totalMl;
  final double goalMl;
  final List<WaterLog> logs;
  final Map<BeverageType, double> beverageBreakdown;

  const DailyStats({
    required this.date,
    required this.totalMl,
    required this.goalMl,
    required this.logs,
    required this.beverageBreakdown,
  });

  double get progressPercent =>
      goalMl > 0 ? (totalMl / goalMl).clamp(0.0, 1.5) : 0.0;

  bool get goalMet => totalMl >= goalMl;
}
