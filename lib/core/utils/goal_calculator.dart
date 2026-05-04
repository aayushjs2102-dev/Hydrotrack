import '../constants/constants.dart';

/// Calculates recommended daily water intake using a modified
/// Holliday-Segar formula: weight_kg × activity multiplier.
class GoalCalculator {
  GoalCalculator._();

  /// Calculate recommended daily intake in ml.
  ///
  /// [weightKg] must be > 0.
  /// Returns null if weight is not provided.
  static double? calculate({
    required double? weightKg,
    required ActivityLevel activityLevel,
  }) {
    if (weightKg == null || weightKg <= 0) return null;

    final goal = weightKg * activityLevel.multiplier;

    // Round to nearest 100 ml for clean display
    return (goal / 100).round() * 100.0;
  }

  /// Returns a fallback default goal.
  static double get defaultGoal => kDefaultGoalMl;
}
