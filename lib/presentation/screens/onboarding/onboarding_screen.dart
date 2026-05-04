import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/goal_calculator.dart';
import '../../../data/models/models.dart';

import '../../providers/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Form data
  UnitType _unitType = UnitType.ml;
  double _weight = 70;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  double? _calculatedGoal;

  @override
  void initState() {
    super.initState();
    _calculateGoal();
  }

  void _calculateGoal() {
    setState(() {
      _calculatedGoal = GoalCalculator.calculate(
        weightKg: _weight,
        activityLevel: _activityLevel,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Step indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Text(
                    'STEP ${_currentPage + 1} OF 3',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.5,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  // Progress dots
                  Row(
                    children: List.generate(3, (index) {
                      return Container(
                        width: index == _currentPage ? 32 : 24,
                        height: 4,
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(
                          color:
                              index <= _currentPage
                                  ? AppColors.primary
                                  : AppColors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _buildWelcomePage(context),
                  _buildActivityPage(context),
                  _buildGoalPage(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomePage(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Water illustration
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE0F7FA),
                  Color(0xFF80DEEA),
                  AppColors.primaryContainer,
                ],
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              child: Image.asset(kAppIconAssetPath, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Stay Hydrated,\nStay Healthy',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 48),

          // Unit toggle
          Row(
            children: [
              Text(
                'Unit System',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                ),
                child: Row(
                  children:
                      UnitType.values.map((unit) {
                        final isSelected = _unitType == unit;
                        return GestureDetector(
                          onTap: () => setState(() => _unitType = unit),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isSelected
                                      ? Colors.white
                                      : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusXl,
                              ),
                            ),
                            child: Text(
                              unit.label,
                              style: Theme.of(
                                context,
                              ).textTheme.labelLarge?.copyWith(
                                color:
                                    isSelected
                                        ? AppColors.primary
                                        : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Weight
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'YOUR CURRENT WEIGHT',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                letterSpacing: 1.5,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      fillColor: Colors.transparent,
                      filled: true,
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                    controller: TextEditingController(
                      text: _weight.toInt().toString(),
                    ),
                    onChanged: (v) {
                      final w = double.tryParse(v);
                      if (w != null) {
                        _weight = w;
                        _calculateGoal();
                      }
                    },
                  ),
                ),
                Text(
                  'kg',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _nextPage,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityPage(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),
          Text(
            'What\'s your\nactivity level?',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'This helps us calculate your ideal hydration goal.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 40),

          ...ActivityLevel.values.map((level) {
            final isSelected = _activityLevel == level;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () {
                  setState(() => _activityLevel = level);
                  _calculateGoal();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? AppColors.primary
                            : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    border:
                        isSelected
                            ? null
                            : Border.all(
                              color: AppColors.outlineVariant.withAlpha(38),
                            ),
                  ),
                  child: Text(
                    level.label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isSelected ? Colors.white : AppColors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: 40),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _nextPage,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalPage(BuildContext context) {
    final goal = _calculatedGoal ?? kDefaultGoalMl;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Text(
            'Your Recommended\nDaily Goal',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 40),

          // Goal card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RECOMMENDED GOAL',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '${goal.toInt()}',
                              style: Theme.of(
                                context,
                              ).textTheme.displayMedium?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(
                              text: ' ml',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(25),
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Image.asset(kAppIconAssetPath, fit: BoxFit.cover),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 48),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () => _completeOnboarding(goal),
              child: const Text('Set My Goal'),
            ),
          ),

          const SizedBox(height: 16),
          Text(
            'You can adjust your hydration goal manually\nat any time in settings.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _completeOnboarding(double goal) async {
    // Save profile
    final profileRepo = ref.read(userProfileRepositoryProvider);
    await profileRepo.updateProfile(
      UserProfile(
        name: null,
        weightKg: _weight,
        activityLevel: _activityLevel.name,
        unitPreference: _unitType.name,
        themePreference: 'system',
      ),
    );

    // Save goal
    final goalRepo = ref.read(dailyGoalRepositoryProvider);
    await goalRepo.setGoal(
      DailyGoal(goalMl: goal, effectiveFrom: DateTime.now()),
    );

    // Mark onboarding complete
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kPrefOnboardingComplete, true);

    if (mounted) {
      context.go('/home');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}
