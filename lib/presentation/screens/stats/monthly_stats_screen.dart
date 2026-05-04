import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../providers/providers.dart';

class MonthlyStatsScreen extends ConsumerWidget {
  const MonthlyStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final monthlyTotals = ref.watch(monthlyTotalsProvider);
    final currentGoal = ref.watch(currentGoalProvider);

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
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 8),
                        Text('HydroTrack',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.primary, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('PERFORMANCE ANALYTICS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5, color: AppColors.primary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),

            // Month navigator
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Row(
                  children: [
                    Text(DateHelpers.formatMonthYear(selectedMonth),
                      style: Theme.of(context).textTheme.headlineLarge),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primary),
                      onPressed: () {
                        // Toggle month
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Summary cards
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: monthlyTotals.when(
                  data: (data) {
                    final totalMl = data.values.fold(0.0, (a, b) => a + b);
                    final daysCount = DateHelpers.daysInMonth(selectedMonth);
                    final avgMl = daysCount > 0 ? totalMl / daysCount : 0.0;
                    return Row(
                      children: [
                        Expanded(child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('TOTAL VOLUME',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  letterSpacing: 1, color: AppColors.onSurfaceVariant)),
                              const SizedBox(height: 4),
                              RichText(text: TextSpan(children: [
                                TextSpan(text: (totalMl / 1000).toStringAsFixed(1),
                                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                    fontWeight: FontWeight.w800)),
                                TextSpan(text: ' L',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppColors.onSurfaceVariant)),
                              ])),
                            ],
                          ),
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('DAILY AVERAGE',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  letterSpacing: 1, color: AppColors.onSurfaceVariant)),
                              const SizedBox(height: 4),
                              RichText(text: TextSpan(children: [
                                TextSpan(text: (avgMl / 1000).toStringAsFixed(1),
                                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                    fontWeight: FontWeight.w800)),
                                TextSpan(text: ' L',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppColors.onSurfaceVariant)),
                              ])),
                            ],
                          ),
                        )),
                      ],
                    );
                  },
                  loading: () => const SizedBox(height: 80),
                  error: (_, __) => const SizedBox(height: 80),
                ),
              ),
            ),

            // Calendar heat map
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hydration Consistency',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      // Legend
                      Row(
                        children: [
                          _LegendDot(color: AppColors.primaryDark, label: 'EXCEEDED'),
                          const SizedBox(width: 12),
                          _LegendDot(color: AppColors.primary, label: 'MET'),
                          const SizedBox(width: 12),
                          _LegendDot(color: AppColors.primaryLight, label: 'PARTIAL'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Day headers
                      Row(
                        children: ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'].map((d) =>
                          Expanded(child: Center(child: Text(d,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 9, letterSpacing: 0.5,
                              color: AppColors.onSurfaceVariant))))).toList(),
                      ),
                      const SizedBox(height: 8),
                      // Calendar grid
                      monthlyTotals.when(
                        data: (data) => currentGoal.when(
                          data: (goal) => _buildCalendarGrid(context, ref, data, goal, selectedMonth),
                          loading: () => const SizedBox(height: 200),
                          error: (_, __) => const SizedBox(height: 200),
                        ),
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => const Text('Error'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Goal mastery card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: monthlyTotals.when(
                  data: (data) => currentGoal.when(
                    data: (goal) {
                      final metDays = data.values.where((v) => v >= goal).length;
                      final totalDays = DateHelpers.daysInMonth(selectedMonth);
                      final pct = totalDays > 0 ? (metDays / totalDays * 100).toInt() : 0;
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Goal Mastery',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Colors.white, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text('You\'ve hit your daily ${goal.toInt()}ml target $metDays times this month.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withAlpha(200))),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Text('Monthly Progress',
                                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: Colors.white.withAlpha(180))),
                                const Spacer(),
                                Text('$pct%',
                                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: Colors.white)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: pct / 100,
                              backgroundColor: Colors.white.withAlpha(50),
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                              minHeight: 6,
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(BuildContext context, WidgetRef ref,
      Map<DateTime, double> data, double goal, DateTime month) {
    final daysInMonth = DateHelpers.daysInMonth(month);
    final firstDay = DateTime(month.year, month.month, 1);
    final startWeekday = firstDay.weekday; // 1=Mon

    final cells = <Widget>[];

    // Empty cells for offset
    for (int i = 1; i < startWeekday; i++) {
      cells.add(const SizedBox());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final dayKey = DateHelpers.startOfDay(date);
      final intake = data[dayKey];
      final color = _getHeatColor(intake, goal);
      final isToday = DateHelpers.isToday(date);

      cells.add(GestureDetector(
        onTap: () {
          ref.read(selectedDateProvider.notifier).state = date;
        },
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: isToday ? Border.all(color: AppColors.primary, width: 2) : null,
          ),
          child: Center(
            child: Text(
              '$day',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: intake != null && intake / goal >= 0.75
                    ? Colors.white
                    : AppColors.onSurface,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ));
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1,
      children: cells,
    );
  }

  Color _getHeatColor(double? intake, double goal) {
    if (intake == null || intake == 0) return AppColors.neutral200;
    final ratio = intake / goal;
    if (ratio >= 1.0) return AppColors.primaryDark;
    if (ratio >= 0.75) return AppColors.primary;
    if (ratio >= 0.3) return AppColors.primaryLight;
    return AppColors.neutral200;
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10, height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 9, letterSpacing: 0.5, color: AppColors.onSurfaceVariant)),
      ],
    );
  }
}
