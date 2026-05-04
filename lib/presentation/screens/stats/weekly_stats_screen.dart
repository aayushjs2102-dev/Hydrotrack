import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_helpers.dart';
import '../../providers/providers.dart';

class WeeklyStatsScreen extends ConsumerWidget {
  const WeeklyStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final weekStart = DateHelpers.startOfWeek(selectedDate);
    final weekEnd = DateHelpers.endOfWeek(selectedDate);
    final weeklyTotals = ref.watch(weeklyTotalsProvider);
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
                    Text('WEEKLY INSIGHTS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5, color: AppColors.primary,
                        fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),

            // Week navigator
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () => ref.read(selectedDateProvider.notifier).state =
                          selectedDate.subtract(const Duration(days: 7)),
                      icon: const Icon(Icons.chevron_left, color: AppColors.primary),
                    ),
                    Text(
                      '${DateHelpers.formatShortDate(weekStart)} - ${DateHelpers.formatShortDate(weekEnd)}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    IconButton(
                      onPressed: () => ref.read(selectedDateProvider.notifier).state =
                          selectedDate.add(const Duration(days: 7)),
                      icon: const Icon(Icons.chevron_right, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),

            // Bar chart
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Consumption Trends',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600)),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 200,
                        child: weeklyTotals.when(
                          data: (data) => currentGoal.when(
                            data: (goal) => _buildBarChart(context, data, weekStart, goal),
                            loading: () => const Center(child: CircularProgressIndicator()),
                            error: (_, __) => const Text('Error'),
                          ),
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (_, __) => const Text('Error'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Weekly average
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: weeklyTotals.when(
                  data: (data) {
                    final total = data.values.fold(0.0, (a, b) => a + b);
                    final avg = data.isNotEmpty ? total / 7 : 0.0;
                    return Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('WEEKLY AVERAGE',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              letterSpacing: 1.5, color: AppColors.primary,
                              fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          RichText(text: TextSpan(children: [
                            TextSpan(text: '${avg.toInt()}',
                              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800)),
                            TextSpan(text: ' ml',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.onSurfaceVariant)),
                          ])),
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),
            ),

            // Goal consistency
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: weeklyTotals.when(
                  data: (data) => currentGoal.when(
                    data: (goal) {
                      final metDays = data.values.where((v) => v >= goal).length;
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        ),
                        child: Row(
                          children: [
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('GOAL CONSISTENCY',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    letterSpacing: 1.5, color: AppColors.onSurfaceVariant)),
                                const SizedBox(height: 8),
                                RichText(text: TextSpan(children: [
                                  TextSpan(text: '$metDays/7',
                                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                      fontWeight: FontWeight.w800)),
                                  TextSpan(text: ' Days',
                                    style: Theme.of(context).textTheme.bodyLarge),
                                ])),
                              ],
                            )),
                            SizedBox(
                              width: 48, height: 48,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: metDays / 7,
                                    strokeWidth: 4,
                                    backgroundColor: AppColors.surfaceContainerHighest,
                                    color: AppColors.tertiaryFixedDim,
                                  ),
                                  Text('${(metDays / 7 * 100).toInt()}%',
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700)),
                                ],
                              ),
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

  Widget _buildBarChart(BuildContext context, Map<DateTime, double> data,
      DateTime weekStart, double goal) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: [goal * 1.3, ...data.values].reduce((a, b) => a > b ? a : b),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(
            y: goal,
            color: AppColors.onSurfaceVariant.withAlpha(100),
            strokeWidth: 1,
            dashArray: [8, 4],
            label: HorizontalLineLabel(
              show: true,
              labelResolver: (_) => '${goal.toInt()}ML GOAL',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.onSurfaceVariant, fontSize: 9),
            ),
          ),
        ]),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              const days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(days[value.toInt() % 7],
                  style: Theme.of(context).textTheme.labelSmall),
              );
            },
          )),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(7, (i) {
          final day = weekStart.add(Duration(days: i));
          final dayKey = DateHelpers.startOfDay(day);
          final val = data[dayKey] ?? 0;
          Color barColor;
          if (val >= goal) {
            barColor = AppColors.tertiaryFixedDim;
          } else if (val >= goal * 0.7) {
            barColor = AppColors.primary;
          } else if (val > 0) {
            barColor = AppColors.warning;
          } else {
            barColor = AppColors.surfaceContainerHighest;
          }
          return BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: val > 0 ? val : 50,
              color: barColor,
              width: 24,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
          ]);
        }),
      ),
    );
  }
}
