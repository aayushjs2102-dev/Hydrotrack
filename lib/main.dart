import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'data/database/app_database.dart';
import 'data/services/notification_service.dart';
import 'presentation/providers/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService().init();
  runApp(const ProviderScope(child: HydroTrackApp()));
}

class HydroTrackApp extends ConsumerStatefulWidget {
  const HydroTrackApp({super.key});

  @override
  ConsumerState<HydroTrackApp> createState() => _HydroTrackAppState();
}

class _HydroTrackAppState extends ConsumerState<HydroTrackApp> {
  bool _dbBindingReady = false;
  String? _lastBoundUserId;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _initializeDatabaseBinding();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      (user) => _onAuthStateChanged(user),
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  String? _userKey(User? user) => user?.uid ?? user?.email;

  Future<void> _initializeDatabaseBinding() async {
    final userId = _userKey(FirebaseAuth.instance.currentUser);
    await AppDatabase.setUserId(userId);
    await NotificationService().syncHydrationRemindersFromStorage();
    _lastBoundUserId = userId;
    if (!mounted) return;
    setState(() => _dbBindingReady = true);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    final userId = _userKey(user);
    if (userId == _lastBoundUserId) return;
    await AppDatabase.setUserId(userId);
    await NotificationService().syncHydrationRemindersFromStorage();
    _lastBoundUserId = userId;
    if (!mounted) return;
    resetUserScopedState(ref);
  }

  @override
  Widget build(BuildContext context) {
    if (!_dbBindingReady) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    final authAsync = ref.watch(authCompleteProvider);
    final onboardingAsync = ref.watch(onboardingCompleteProvider);

    if (authAsync is AsyncError || onboardingAsync is AsyncError) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: Text('Error initializing app'))),
      );
    }

    if (authAsync is AsyncLoading ||
        onboardingAsync is AsyncLoading ||
        !authAsync.hasValue ||
        !onboardingAsync.hasValue) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    final router = createRouter(
      authComplete: authAsync.value!,
      onboardingComplete: onboardingAsync.value!,
    );

    return MaterialApp.router(
      title: 'HydroTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
