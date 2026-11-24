import 'dart:io';
import '../entities/user_entity.dart';
import '../entities/user_profile.dart';

abstract class AuthRepository {
  /// Sign out the currently authenticated user.
  Future<void> signOut();

  /// Verify email OTP code.
  Future<void> verifyEmailOtp({required String email, required String code});

  /// Resend email OTP code.
  Future<void> resendEmailOtp({required String email});

  /// Fetch the current user's profile details.
  Future<UserProfile> getProfile();

  /// Create or update user profile.
  Future<void> createOrUpdateProfile({
    required String name,
    required String phone,
    required String gender,
    required String dob,
    required String email,
    required String userId,
    String? photoUrl,
  });

  /// Uploads patient profile picture to Supabase Storage, updates remote & local profile, and returns the public URL.
  Future<String> uploadProfilePicture({
    required String patientId,
    required File imageFile,
  });

  /// Returns the current user entity, or null if not authenticated.
  UserEntity? getCurrentUser();

  /// Sign in with email and password.
  Future<UserEntity> signIn({required String email, required String password});

  /// Sign up with email and password.
  Future<UserEntity> signUp({required String email, required String password});

  /// Sign in with Google authentication.
  Future<void> signInWithGoogle();

  /// Send password reset OTP code to the given email address.
  Future<void> sendPasswordResetOtp({required String email});

  /// Verify OTP and reset password.
  Future<void> resetPasswordWithOtp({
    required String email,
    required String code,
    required String newPassword,
  });
}
