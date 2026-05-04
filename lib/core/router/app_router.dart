import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/onboarding/onboarding_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/stats/daily_stats_screen.dart';
import '../../presentation/screens/stats/weekly_stats_screen.dart';
import '../../presentation/screens/stats/monthly_stats_screen.dart';
import '../../presentation/screens/reminders/reminders_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/auth/auth_screen.dart';
import '../../presentation/screens/shell/app_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

/// GoRouter configuration for the app.
GoRouter createRouter({required bool authComplete, required bool onboardingComplete}) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: authComplete ? (onboardingComplete ? '/home' : '/onboarding') : '/auth',
    routes: [
      // Auth
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),

      // Onboarding (not in shell)
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Main app with bottom navigation shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          // Home branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),

          // Stats branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stats',
                builder: (context, state) => const DailyStatsScreen(),
                routes: [
                  GoRoute(
                    path: 'weekly',
                    builder: (context, state) => const WeeklyStatsScreen(),
                  ),
                  GoRoute(
                    path: 'monthly',
                    builder: (context, state) => const MonthlyStatsScreen(),
                  ),
                ],
              ),
            ],
          ),

          // Reminders branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reminders',
                builder: (context, state) => const RemindersScreen(),
              ),
            ],
          ),

          // Profile branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
