import 'package:peakform_ai/services/body_metrics_service.dart';
import 'package:peakform_ai/services/coach_feedback_service.dart';
import 'package:peakform_ai/services/game_notification_service.dart';
import 'package:peakform_ai/services/game_schedule_service.dart';
import 'package:peakform_ai/services/nutrition_log_service.dart';
import 'package:peakform_ai/services/profile_avatar_service.dart';
import 'package:peakform_ai/services/supabase_service.dart';
import 'package:peakform_ai/services/training_preferences_service.dart';
import 'package:peakform_ai/services/training_session_override_service.dart';
import 'package:peakform_ai/services/user_profile_service.dart';
import 'package:peakform_ai/services/workout_log_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static Stream<AuthState> get authStateChanges =>
      SupabaseService.client.auth.onAuthStateChange;

  static Session? get session => SupabaseService.client.auth.currentSession;

  static Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    await SupabaseService.client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'needs_sports_setup': true,
      },
    );

    // Require sports selection the first time this account enters the app.
    if (SupabaseService.currentUser != null) {
      await TrainingPreferencesService.instance.markSportsSetupPending();
    }
  }

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await SupabaseService.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await SupabaseService.client.auth.signOut();
  }

  /// Deletes the signed-in account and the training data stored with it.
  /// Requires section 8 of supabase/schema.sql on the project.
  static Future<void> deleteAccount({required String password}) async {
    final user = SupabaseService.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw AuthException('Sign in to delete your account.');
    }

    await SupabaseService.client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    try {
      await UserProfileService.instance.clearRemoteAvatar();
    } catch (_) {
      // The account delete below also removes stored photos.
    }

    try {
      await SupabaseService.client.rpc('delete_own_account');
    } on PostgrestException catch (error) {
      final message = error.message.toLowerCase();
      if (message.contains('delete_own_account') &&
          (message.contains('does not exist') ||
              message.contains('schema cache'))) {
        throw AuthException(
          'Account deletion is not enabled yet. Run section 8 of supabase/schema.sql, then try again.',
        );
      }
      throw AuthException(error.message);
    }

    await _wipeLocalAccountData();
    await signOut();
  }

  static Future<void> _wipeLocalAccountData() async {
    UserProfileService.instance.clear();
    WorkoutLogService.instance.clear();
    NutritionLogService.instance.clear();
    BodyMetricsService.instance.clear();
    GameScheduleService.instance.clear();
    TrainingPreferencesService.instance.clear();
    TrainingSessionOverrideService.instance.clear();
    await ProfileAvatarService.instance.clearAvatar();
    await CoachFeedbackService.instance.clear();
    await TrainingSessionOverrideService.instance.persist();
    await GameNotificationService.instance.cancelAll();

    final prefs = await SharedPreferences.getInstance();
    const keys = {
      'local_workout_days',
      'local_nutrition_logs',
      'body_metrics',
      'body_metrics_history',
      'local_scheduled_games',
      'coach_feedback_log',
      'training_daily_overrides',
      'training_sports',
      'training_intensity',
      'training_location',
      'profile_avatar_path',
    };
    for (final key in prefs.getKeys().toList()) {
      if (keys.contains(key) || key.startsWith('sports_setup_completed_')) {
        await prefs.remove(key);
      }
    }
  }

  static Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = SupabaseService.currentUser;
    final email = user?.email;
    if (email == null || email.isEmpty) {
      throw AuthException('No email found for this account.');
    }

    await SupabaseService.client.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );

    await SupabaseService.client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }
}
