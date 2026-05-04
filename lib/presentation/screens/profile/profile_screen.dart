import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../widgets/user_avatar.dart';
import '../../../data/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/constants.dart';
import '../../../data/database/app_database.dart';
import '../../providers/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _displayNameForProfile(String? localName) {
    final trimmedLocal = localName?.trim();
    if (trimmedLocal != null && trimmedLocal.isNotEmpty) {
      return trimmedLocal;
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    final firebaseName = firebaseUser?.displayName?.trim();
    if (firebaseName != null && firebaseName.isNotEmpty) {
      return firebaseName;
    }

    final email = firebaseUser?.email?.trim();
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }

    return 'Hydro User';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final currentGoal = ref.watch(currentGoalProvider);
    final streak = ref.watch(streakProvider);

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
                      'SETTINGS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Profile',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ],
                ),
              ),
            ),

            // Profile avatar card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Row(
                    children: [
                      const UserAvatar(size: 64),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            profile.when(
                              data:
                                  (p) => Text(
                                    _displayNameForProfile(p.name),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                              loading: () => const Text('Loading...'),
                              error: (_, __) => const Text('Error'),
                            ),
                            streak.when(
                              data:
                                  (s) =>
                                      s > 0
                                          ? Row(
                                            children: [
                                              const Icon(
                                                Icons.local_fire_department,
                                                color: AppColors.tertiary,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '$s Day Streak',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      color: AppColors.tertiary,
                                                    ),
                                              ),
                                            ],
                                          )
                                          : Text(
                                            'Let\'s start tracking!',
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                          ),
                              loading: () => const SizedBox.shrink(),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Settings grid
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  children: [
                    // Hydration Goal
                    _SettingCard(
                      icon: Icons.flag_outlined,
                      label: 'HYDRATION GOAL',
                      value: currentGoal.when(
                        data: (g) => '${g.toInt()} ml',
                        loading: () => '...',
                        error: (_, __) => '--',
                      ),
                      onTap:
                          () => _showEditGoal(
                            context,
                            ref,
                            currentGoal.valueOrNull ?? kDefaultGoalMl,
                          ),
                    ),
                    const SizedBox(height: 12),
                    // Weight
                    _SettingCard(
                      icon: Icons.monitor_weight_outlined,
                      label: 'WEIGHT',
                      value: profile.when(
                        data:
                            (p) =>
                                p.weightKg != null
                                    ? '${p.weightKg!.toInt()} kg'
                                    : 'Not set',
                        loading: () => '...',
                        error: (_, __) => '--',
                      ),
                      onTap: () => _showEditWeight(context, ref),
                    ),
                  ],
                ),
              ),
            ),

            // Data management
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DATA MANAGEMENT',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SettingCard(
                      icon: Icons.file_download_outlined,
                      label: 'EXPORT DATA',
                      value: 'Download your data as CSV',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Export coming soon!')),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _SettingCard(
                      icon: Icons.delete_forever_outlined,
                      label: 'DELETE ALL DATA',
                      value: 'Permanently remove all records',
                      isDestructive: true,
                      onTap: () => _confirmDeleteAll(context, ref),
                    ),
                    const SizedBox(height: 12),
                    _SettingCard(
                      icon: Icons.logout,
                      label: 'LOG OUT',
                      value: 'Sign out of your account',
                      onTap: () async {
                        // Sign out of Firebase (Google + Auth)
                        final authService = ref.read(authServiceProvider);
                        await authService.signOut();
                        await AppDatabase.setUserId(null);
                        resetUserScopedState(ref);
                        // Also clear the SharedPreferences flag
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove('auth_complete');
                        ref.invalidate(authCompleteProvider);
                        if (context.mounted) {
                          context.go('/auth');
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),

            // App version
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 100),
                child: Center(
                  child: Text(
                    'HydroTrack v1.0.0',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditGoal(BuildContext context, WidgetRef ref, double currentGoal) {
    double newGoal = currentGoal;
    showModalBottomSheet(
      context: context,
      builder:
          (context) => Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Set Daily Goal',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                TextField(
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(suffixText: 'ml'),
                  controller: TextEditingController(
                    text: currentGoal.toInt().toString(),
                  ),
                  onChanged: (v) {
                    final parsed = double.tryParse(v);
                    if (parsed != null) newGoal = parsed;
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      final goalRepo = ref.read(dailyGoalRepositoryProvider);
                      await goalRepo.updateGoal(newGoal);
                      refreshAllData(ref);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _showEditWeight(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder:
          (context) => Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Update Weight',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                TextField(
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(suffixText: 'kg'),
                  onSubmitted: (v) async {
                    final parsed = double.tryParse(v);
                    if (parsed != null) {
                      final repo = ref.read(userProfileRepositoryProvider);
                      await repo.updateField('weight_kg', parsed);
                      refreshAllData(ref);
                    }
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
    );
  }

  void _confirmDeleteAll(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete All Data?'),
            content: const Text(
              'This will permanently remove all your water logs, goals, and reminders. This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  await AppDatabase.deleteAllData();
                  refreshAllData(ref);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('All data has been deleted.'),
                      ),
                    );
                  }
                },
                child: Text('Delete', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SettingCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color:
                      isDestructive
                          ? AppColors.error.withAlpha(25)
                          : AppColors.surfaceContainerLow,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isDestructive ? AppColors.error : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isDestructive ? AppColors.error : null,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: AppColors.onSurfaceVariant.withAlpha(100),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
