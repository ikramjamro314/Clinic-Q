import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app/app_routes.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';

class AppInitializer {
  static const String _onboardingKey = 'has_seen_onboarding';

  static Future<String> initializeAndGetRoute() async {
    return AppRoutes.splash;
  }

  static Future<String> getNextRoute(AuthRepository authRepository) async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool(_onboardingKey) ?? false;

    if (!hasSeenOnboarding) {
      return AppRoutes.onboarding;
    }

    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      return AppRoutes.login;
    }

    if (session.isExpired) {
      try {
        final refreshRes = await Supabase.instance.client.auth.refreshSession();
        if (refreshRes.session == null) {
          await Supabase.instance.client.auth.signOut();
          return AppRoutes.login;
        }
      } catch (e) {
        debugPrint('[AppInitializer] Stale session refresh failed: $e');
        try {
          await Supabase.instance.client.auth.signOut();
        } catch (_) {}
        return AppRoutes.login;
      }
    }

    final user = authRepository.getCurrentUser();

    if (user == null) {
      return AppRoutes.login;
    }

    return AppRoutes.home;
  }

  static Future<void> markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }
}
