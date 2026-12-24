import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/presentation/providers/auth_provider.dart';
import 'features/authentication/presentation/screens/login_screen.dart';
import 'main_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/notification_service.dart';
import 'core/dev/seed_service.dart';

late final SharedPreferences sharedPreferences;

/// Notifier quản lý ThemeMode (light / dark)
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    final modeStr = sharedPreferences.getString(_key);
    if (modeStr == 'light') return ThemeMode.light;
    if (modeStr == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  void setLight() {
    state = ThemeMode.light;
    sharedPreferences.setString(_key, 'light');
  }

  void setDark() {
    state = ThemeMode.dark;
    sharedPreferences.setString(_key, 'dark');
  }

  void setSystem() {
    state = ThemeMode.system;
    sharedPreferences.setString(_key, 'system');
  }

  void toggle() {
    if (state == ThemeMode.dark) {
      setLight();
    } else {
      setDark();
    }
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  sharedPreferences = await SharedPreferences.getInstance();

  await NotificationService.init();

  // Chỉ chạy seed dữ liệu mẫu khi bật cờ ENABLE_DEV_SEED=true trong môi trường debug
  const enableDevSeed = bool.fromEnvironment('ENABLE_DEV_SEED', defaultValue: false);
  if (kDebugMode && enableDevSeed) {
    Future.microtask(() async {
      try {
        await SeedService().seedAll();
        debugPrint('[SeedService] Tự động cập nhật dữ liệu seed lên Firebase thành công!');
      } catch (e) {
        debugPrint('[SeedService] Lỗi tự động seed Firebase: $e');
      }
    });
  }

  runApp(const ProviderScope(child: SmartPetCareApp()));
}

class SmartPetCareApp extends ConsumerWidget {
  const SmartPetCareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Smart Pet Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const _AuthGate(),
    );
  }
}

/// Widget cổng xác thực: tự động điều hướng dựa trên trạng thái đăng nhập Firebase
class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authController = ref.watch(authControllerProvider);

    // Khi controller đang load (khởi động app hoặc đang xử lý login)
    if (authController.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 800),
                builder: (_, value, child) => Opacity(
                  opacity: value,
                  child: Transform.scale(scale: 0.8 + value * 0.2, child: child),
                ),
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🐾', style: TextStyle(fontSize: 48)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Smart Pet Care',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Yêu thương không giới hạn 🐾',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              const CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2.5,
              ),
            ],
          ),
        ),
      );
    }

    // Đã có user → vào MainScreen
    if (authController.value != null) {
      return const MainScreen();
    }

    // Lỗi khởi động Firebase / Session -> chuyển sang LoginScreen để đăng nhập
    if (authController.hasError) {
      debugPrint('[Main] Auth gate error detected: ${authController.error}');
      return const LoginScreen();
    }

    // Chưa đăng nhập → Màn hình Login
    return const LoginScreen();
  }
}
