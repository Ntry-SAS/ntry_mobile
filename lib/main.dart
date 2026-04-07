import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/providers/lock_provider.dart';
import 'package:ntry_mobile/providers/user_provider.dart';
import 'package:ntry_mobile/routing/app_router.dart';
import 'package:ntry_mobile/services/ble_service.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  authServiceInstance = AuthService();
  userProviderInstance = UserProvider();
  lockProviderInstance = LockProvider();
  themeNotifierInstance = ThemeNotifier();
  bleServiceInstance = BleService();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router;
  bool _splashVisible = true;
  bool _splashRemoved = false;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(authServiceInstance);
    _waitForReady();
  }

  Future<void> _waitForReady() async {
    final minDuration = Future.delayed(const Duration(milliseconds: 1500));

    // Wait for auth to initialize (may already be done).
    if (!authServiceInstance.isInitialized) {
      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 50));
        return !authServiceInstance.isInitialized;
      });
    }

    // Ensure the minimum splash duration has elapsed.
    await minDuration;

    if (!mounted) return;
    // Start fade-out.
    setState(() => _splashVisible = false);
    // Remove from tree after the fade completes.
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) setState(() => _splashRemoved = true);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeNotifierInstance,
      builder: (context, _) => MaterialApp.router(
      title: 'Ntry',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeNotifierInstance.mode,
      routerConfig: _router,
      builder: (context, child) { 
        return Stack(
          children: [
            child!,
            if (!_splashRemoved)
              IgnorePointer(
                ignoring: !_splashVisible,
                child: AnimatedOpacity(
                  opacity: _splashVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 400),
                  child: const SplashScreen(),
                ),
              ),
          ],
        );
      },
    ),
    );
  }
}
