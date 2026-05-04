// App-wide constants for HydroTrack.

/// Beverage types supported by the tracker.
enum BeverageType {
  water('Water', '💧'),
  tea('Tea', '🍵'),
  coffee('Coffee', '☕'),
  juice('Juice', '🧃'),
  sportsDrink('Sports Drink', '⚡');

  const BeverageType(this.label, this.emoji);
  final String label;
  final String emoji;
}

/// Unit system for measurements.
enum UnitType {
  ml('ml'),
  oz('oz');

  const UnitType(this.label);
  final String label;
}

/// Activity levels for goal calculation.
enum ActivityLevel {
  sedentary('Sedentary', 30),
  moderate('Lightly Active', 35),
  active('Very Active / Athlete', 40);

  const ActivityLevel(this.label, this.multiplier);
  final String label;
  final int multiplier;
}

/// Preset quick-add volumes in ml.
const List<int> kQuickAddPresets = [150, 250, 350, 500];

/// Default daily goal if no profile is set (ml).
const double kDefaultGoalMl = 2000;

/// Maximum single log entry (ml).
const double kMaxLogAmountMl = 2000;

/// SharedPreferences keys.
const String kPrefOnboardingComplete = 'onboarding_complete';
const String kPrefThemeMode = 'theme_mode';

/// Canonical app icon asset path for in-app branding surfaces.
const String kAppIconAssetPath = 'assets/images/app_icon.png';
