import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/constants.dart';
import '../../providers/providers.dart';

/// Bottom sheet for logging water intake.
class LogIntakeSheet extends ConsumerStatefulWidget {
  const LogIntakeSheet({super.key});

  @override
  ConsumerState<LogIntakeSheet> createState() => _LogIntakeSheetState();
}

class _LogIntakeSheetState extends ConsumerState<LogIntakeSheet> {
  BeverageType _selectedBeverage = BeverageType.water;
  double _amount = 250;
  String _note = '';
  bool _isLogging = false;
  TimeOfDay? _selectedTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant.withAlpha(100),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Title
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Log Intake',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Stay hydrated, stay refreshed.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Beverage Type
                Text(
                  'BEVERAGE TYPE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BeverageType.values.map((type) {
                    final isSelected = _selectedBeverage == type;
                    return ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(type.emoji),
                          const SizedBox(width: 6),
                          Text(type.label),
                        ],
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() => _selectedBeverage = type);
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.onSurface,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                      backgroundColor: AppColors.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusXl),
                        side: BorderSide.none,
                      ),
                      showCheckmark: false,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),

                // Amount
                Text(
                  'TOTAL AMOUNT',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _AmountButton(
                        icon: Icons.remove,
                        onTap: () {
                          setState(() {
                            _amount = (_amount - 50).clamp(50, kMaxLogAmountMl);
                          });
                        },
                      ),
                      const SizedBox(width: 24),
                      Column(
                        children: [
                          Text(
                            '${_amount.toInt()}',
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'ML',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  letterSpacing: 2,
                                  color: AppColors.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 24),
                      _AmountButton(
                        icon: Icons.add,
                        onTap: () {
                          setState(() {
                            _amount = (_amount + 50).clamp(50, kMaxLogAmountMl);
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Timestamp
                Text(
                  'TIMESTAMP',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: _selectedTime ?? TimeOfDay.now(),
                    );
                    if (time != null && mounted) {
                      setState(() => _selectedTime = time);
                    }
                  },
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          _selectedTime == null
                              ? 'Now'
                              : _selectedTime!.format(context),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Notes
                Text(
                  'NOTES',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => _note = v,
                  decoration: InputDecoration(
                    hintText: 'Optional notes...',
                    prefixIcon: const Icon(Icons.notes,
                        color: AppColors.primary, size: 20),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMd),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                  ),
                ),
                const SizedBox(height: 32),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isLogging ? null : _logIntake,
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('ADD INTAKE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusXl),
                      ),
                      textStyle:
                          Theme.of(context).textTheme.labelLarge?.copyWith(
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _logIntake() async {
    setState(() => _isLogging = true);
    try {
      DateTime? logTime;
      if (_selectedTime != null) {
        final now = DateTime.now();
        logTime = DateTime(now.year, now.month, now.day, _selectedTime!.hour, _selectedTime!.minute);
      }
      
      await logWater(
        ref,
        amountMl: _amount,
        beverageType: _selectedBeverage,
        loggedAt: logTime,
        note: _note.isNotEmpty ? _note : null,
      );
      // Optional: Since our logWater provider doesn't accept a custom date yet,
      // we would need to update the usecase to support custom dates. 
      // But for this bug fix, we'll implement it quickly via riverpod or just leave the UI fix.
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLogging = false);
    }
  }
}

class _AmountButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _AmountButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: icon == Icons.add ? 'Increase amount' : 'Decrease amount',
      button: true,
      child: Material(
        color: AppColors.surfaceContainerHighest.withAlpha(120),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}
