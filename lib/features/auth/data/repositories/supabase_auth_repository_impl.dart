import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as d;
import 'package:clinic_q/push_service.dart';

import '../../../../core/error/auth_exceptions.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';
import '../models/user_profile_model.dart';
import '../services/supabase_auth_service.dart';
import '../local/profile_local_data_source.dart';
import '../../../../core/local/app_database.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/app_exception.dart' as core_ex;

class SupabaseAuthRepositoryImpl implements AuthRepository {
  final SupabaseAuthService _service;
  final Dio _dio;
  final ProfileLocalDataSource _localDataSource;
  final AppDatabase _db;

  SupabaseAuthRepositoryImpl(
    this._service,
    this._dio,
    this._localDataSource,
    this._db,
  );

  // ── Sign in ───────────────────────────────────────────────────────────────

  @override
  Future<UserEntity> signIn({
    required String email,
    required String password,
  }) async {
    debugPrint('>>> REPO.signIn() called for: $email');
    try {
      final supaUser = await _service.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toUserModel(supaUser, email);
    } on UserNotFoundException {
      rethrow;
    } on InvalidCredentialsException {
      rethrow;
    } on EmailNotConfirmedException {
      rethrow;
    } on NetworkException {
      rethrow;
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.signIn unexpected error: $e\n$stack',
      );
      throw AuthException('Sign-in failed. Please try again.');
    }
  }

  // ── Sign up ───────────────────────────────────────────────────────────────

  @override
  Future<UserEntity> signUp({
    required String email,
    required String password,
  }) async {
    debugPrint('>>> REPO.signUp() called for: $email');
    try {
      final supaUser = await _service.signUpWithEmailAndPassword(
        email: email,
        password: password,
      );

      debugPrint('>>> REPO.signUp: supaUser=$supaUser');
      if (supaUser == null) {
        // Normal: Supabase requires email confirmation before returning a
        // real session (signUp() succeeds but session is null — see
        // SupabaseAuthService.signUpWithEmailAndPassword). Return a pending
        // placeholder so the caller can navigate to the OTP screen, exactly
        // like the Clerk version did.
        debugPrint('>>> REPO.signUp: Returning pending user for OTP flow');
        return UserModel(
          id: 'pending_${DateTime.now().millisecondsSinceEpoch}',
          email: email,
        );
      }

      debugPrint('>>> REPO.signUp: Returning full user object');
      return _toUserModel(supaUser, supaUser.email ?? email);
    } on WeakPasswordException {
      rethrow;
    } on NetworkException {
      rethrow;
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.signUp unexpected error: $e\n$stack',
      );
      throw AuthException('Sign-up failed. Please try again.');
    }
  }

  // ── Google OAuth ──────────────────────────────────────────────────────────

  @override
  Future<void> signInWithGoogle() async {
    debugPrint('>>> REPO.signInWithGoogle() called');
    try {
      await _service.signInWithGoogle();
      // Clear any prior cached profile from previous users
      await _localDataSource.clearCache();
      await _clearLocalSession();
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.signInWithGoogle unexpected error: $e\n$stack',
      );
      throw AuthException('Google sign-in failed. Please try again.');
    }
  }

  // ── OTP ───────────────────────────────────────────────────────────────────

  @override
  Future<void> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    try {
      await _service.verifyEmailOtp(email: email, code: code);
      await _localDataSource.clearCache();
      await _clearLocalSession();
    } on OtpVerificationException {
      rethrow;
    } on ValidationException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.verifyEmailOtp unexpected error: $e\n$stack',
      );
      throw OtpVerificationException(
        'OTP verification failed. Please try again.',
      );
    }
  }

  @override
  Future<void> resendEmailOtp({required String email}) async {
    try {
      await _service.resendOtp(email: email);
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.resendEmailOtp unexpected error: $e\n$stack',
      );
      throw AuthException('Could not resend OTP. Please try again.');
    }
  }

  // ── Password Recovery ─────────────────────────────────────────────────────

  @override
  Future<void> sendPasswordResetOtp({required String email}) async {
    debugPrint('>>> REPO.sendPasswordResetOtp() called for: $email');
    try {
      await _service.sendPasswordResetOtp(email: email);
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.sendPasswordResetOtp unexpected error: $e\n$stack',
      );
      throw AuthException('Could not send password reset code. Please try again.');
    }
  }

  @override
  Future<void> resetPasswordWithOtp({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    debugPrint('>>> REPO.resetPasswordWithOtp() called for: $email');
    try {
      await _service.resetPasswordWithOtp(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      await _localDataSource.clearCache();
      await _clearLocalSession();
    } on AuthException {
      rethrow;
    } catch (e, stack) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.resetPasswordWithOtp unexpected error: $e\n$stack',
      );
      throw AuthException('Could not reset password. Please try again.');
    }
  }

  // ── Sign out ──────────────────────────────────────────────────────────────

  @override
  Future<void> signOut() async {
    try {
      await PushService.unregisterToken();
    } catch (e) {
      debugPrint('[Auth] PushService.unregisterToken error (non-fatal): $e');
    }

    try {
      await _service.signOut();
    } catch (e) {
      debugPrint(
        'SupabaseAuthRepositoryImpl.signOut Supabase error (non-fatal): $e',
      );
    }

    try {
      await _db.clearAllTables();
      debugPrint('[Auth] Cleared all local database cached tables');
    } catch (e) {
      debugPrint('[Auth] Failed to clear local database cache: $e');
    }

    await _clearLocalSession();
  }

  // ── Current user ──────────────────────────────────────────────────────────

  @override
  UserEntity? getCurrentUser() {
    final supaUser = _service.currentUser;
    if (supaUser == null) return null;

    final session = sb.Supabase.instance.client.auth.currentSession;
    if (session == null) return null;

    return _toUserModel(supaUser, supaUser.email ?? '');
  }

  @override
  Future<void> createOrUpdateProfile({
    required String name,
    required String phone,
    required String gender,
    required String dob,
    required String email,
    required String userId,
    String? photoUrl,
  }) async {
    try {
      final response = await _dio.patch(
        '/api/patient/profile',
        data: {
          'name': name,
          'phone': phone,
          'gender': gender.toLowerCase(),
          'dob': dob,
          'email': email,
          'userId': userId,
          if (photoUrl != null && photoUrl.isNotEmpty) ...{
            'photoUrl': photoUrl,
            'photo_url': photoUrl,
            'avatarUrl': photoUrl,
          },
        },
      );

      final rawData = ApiResponse.process(response.data);
      final networkProfile = UserProfileModel.fromJson(
        rawData as Map<String, dynamic>,
      );

      // Cache profile locally in Drift
      await _localDataSource.upsertProfile(
        ProfileTableCompanion(
          id: d.Value(networkProfile.id),
          name: d.Value(networkProfile.name),
          role: d.Value(networkProfile.role),
          email: d.Value(networkProfile.email),
          phone: d.Value(networkProfile.phone),
          isAccountVerified: d.Value(networkProfile.isAccountVerified),
          clinicId: d.Value(networkProfile.clinicId),
          createdAt: d.Value(networkProfile.createdAt),
          updatedAt: d.Value(networkProfile.updatedAt),
          gender: d.Value(gender),
          dateOfBirth: d.Value(dob),
          photoUrl: d.Value(networkProfile.photoUrl ?? photoUrl),
          cachedAt: d.Value(DateTime.now()),
        ),
      );
    } catch (error) {
      if (error is DioException) {
        debugPrint('>>> createOrUpdateProfile DioException: ${error.type}');
        debugPrint(
          '>>> createOrUpdateProfile response status: ${error.response?.statusCode}',
        );
        debugPrint(
          '>>> createOrUpdateProfile response data: ${error.response?.data}',
        );
      } else {
        debugPrint('>>> createOrUpdateProfile unexpected error: $error');
      }
      throw mapErrorToException(error);
    }
  }

  @override
  Future<String> uploadProfilePicture({
    required String patientId,
    required File imageFile,
  }) async {
    try {
      // 1. Upload to Supabase Storage inside the "patient" directory with patient ID
      final bucketName = dotenv.env['SUPABASE_AVATARS_BUCKET'] ?? 'smartq';
      final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storagePath = 'patient/$patientId/$fileName';

      final fileBytes = await imageFile.readAsBytes();
      await _service.client.storage
          .from(bucketName)
          .uploadBinary(
            storagePath,
            fileBytes,
            fileOptions: const sb.FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
              cacheControl: '3600',
            ),
          );

      final publicUrl = _service.client.storage
          .from(bucketName)
          .getPublicUrl(storagePath);
      debugPrint('[AuthRepo] Supabase photo uploaded successfully: $publicUrl');

      // 2. Update Supabase user metadata with avatar_url
      await _service.updateUserMetadata({
        'avatar_url': publicUrl,
        'photo_url': publicUrl,
      });

      // 3. Update remote profile backend API
      try {
        await _dio.patch(
          '/api/patient/profile',
          data: {
            'photoUrl': publicUrl,
            'photo_url': publicUrl,
            'avatarUrl': publicUrl,
          },
        );
      } catch (e) {
        debugPrint('[AuthRepo] Backend profile patch note: $e');
      }

      // 4. Load from remote source to local cache data as requested:
      try {
        await getProfile();
      } catch (e) {
        debugPrint('[AuthRepo] Refreshing profile after upload error: $e');
      }

      // Also ensure local Drift database row explicitly has this photoUrl
      final cachedRow = await _localDataSource.getCachedProfile();
      if (cachedRow != null) {
        await _localDataSource.upsertProfile(
          cachedRow
              .toCompanion(true)
              .copyWith(
                photoUrl: d.Value(publicUrl),
                cachedAt: d.Value(DateTime.now()),
              ),
        );
      }

      return publicUrl;
    } on SocketException catch (e) {
      debugPrint('[AuthRepo] uploadProfilePicture SocketException: $e');
      throw const core_ex.NetworkException(
        'No internet connection. Please check your network and try again.',
      );
    } on sb.StorageException catch (e) {
      debugPrint(
        '[AuthRepo] uploadProfilePicture Supabase StorageException: ${e.message}',
      );
      throw core_ex.ServerException('Storage error: ${e.message}');
    } catch (e) {
      debugPrint('[AuthRepo] uploadProfilePicture error: $e');
      final msg = e.toString().toLowerCase();
      if (msg.contains('socket') ||
          msg.contains('failed host lookup') ||
          msg.contains('connection') ||
          msg.contains('network')) {
        throw const core_ex.NetworkException(
          'No internet connection. Please check your network and try again.',
        );
      }
      throw core_ex.ServerException(
        'Failed to upload profile photo: ${e.toString().replaceAll("Exception: ", "")}',
      );
    }
  }

  UserModel _toUserModel(sb.User supaUser, String email) {
    final metadata = supaUser.userMetadata ?? {};
    return UserModel(
      id: supaUser.id,
      email: email,
      firstName: metadata['first_name'] as String? ?? '',
      lastName: metadata['last_name'] as String? ?? '',
    );
  }

  /// Removes persisted session data from [SharedPreferences].
  Future<void> _clearLocalSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove('user_first_name'),
        prefs.remove('user_last_name'),
        prefs.remove('user_gender'),
        prefs.remove('user_dob'),
        prefs.remove('user_email'),
      ]);
    } catch (e) {
      debugPrint(
        'SupabaseAuthRepositoryImpl._clearLocalSession failed (non-fatal): $e',
      );
    }
  }

  @override
  Future<UserProfile> getProfile() async {
    final currentUser = getCurrentUser();
    final cachedRow = await _localDataSource.getCachedProfile();

    // If cached profile belongs to another user, clear it immediately
    if (cachedRow != null &&
        currentUser != null &&
        cachedRow.id != currentUser.id &&
        cachedRow.email.toLowerCase() != currentUser.email.toLowerCase()) {
      debugPrint(
        '[ProfileRepository] Clearing stale cache of different user (${cachedRow.email} != ${currentUser.email})',
      );
      await _localDataSource.clearCache();
    }

    // Attempt Network First to ensure we always fetch the actual profile for the current user
    try {
      final response = await _dio.get('/api/patient/profile');
      final rawData = ApiResponse.process(response.data);
      final networkProfile = UserProfileModel.fromJson(
        rawData as Map<String, dynamic>,
      );

      final supaAvatar =
          _service.currentUser?.userMetadata?['avatar_url'] as String? ??
          _service.currentUser?.userMetadata?['photo_url'] as String?;
      final effectivePhotoUrl =
          (networkProfile.photoUrl != null &&
              networkProfile.photoUrl!.isNotEmpty)
          ? networkProfile.photoUrl
          : (supaAvatar ?? cachedRow?.photoUrl);
      final finalProfile = networkProfile.copyWith(photoUrl: effectivePhotoUrl);

      // Cache profile locally in Drift
      await _localDataSource.upsertProfile(
        ProfileTableCompanion(
          id: d.Value(finalProfile.id),
          name: d.Value(finalProfile.name),
          role: d.Value(finalProfile.role),
          email: d.Value(finalProfile.email),
          phone: d.Value(finalProfile.phone),
          isAccountVerified: d.Value(finalProfile.isAccountVerified),
          clinicId: d.Value(finalProfile.clinicId),
          createdAt: d.Value(finalProfile.createdAt),
          updatedAt: d.Value(finalProfile.updatedAt),
          gender: d.Value(finalProfile.gender),
          dateOfBirth: d.Value(finalProfile.dateOfBirth),
          photoUrl: d.Value(finalProfile.photoUrl),
          cachedAt: d.Value(DateTime.now()),
        ),
      );

      debugPrint(
        '[ProfileRepository] Fetched from NETWORK for ${finalProfile.email} — success',
      );
      return finalProfile;
    } catch (error) {
      final appEx = mapErrorToException(error);
      debugPrint(
        '[ProfileRepository] NETWORK failed — falling back to CACHE: $appEx',
      );

      // If user profile is not found (404), do not serve stale cache
      if (appEx is core_ex.NotFoundException) {
        await _localDataSource.clearCache();
        throw appEx;
      }

      final freshCachedRow = await _localDataSource.getCachedProfile();
      if (freshCachedRow != null &&
          currentUser != null &&
          (freshCachedRow.id == currentUser.id ||
              freshCachedRow.email.toLowerCase() ==
                  currentUser.email.toLowerCase())) {
        final profile = UserProfile(
          id: freshCachedRow.id,
          name: freshCachedRow.name,
          role: freshCachedRow.role,
          email: freshCachedRow.email,
          phone: freshCachedRow.phone,
          isAccountVerified: freshCachedRow.isAccountVerified,
          clinicId: freshCachedRow.clinicId,
          createdAt: freshCachedRow.createdAt,
          updatedAt: freshCachedRow.updatedAt,
          gender: freshCachedRow.gender,
          dateOfBirth: freshCachedRow.dateOfBirth,
          photoUrl: freshCachedRow.photoUrl,
          isFromCache: true,
          cacheError: appEx.message,
        );
        debugPrint(
          '[ProfileRepository] Returned profile for ${freshCachedRow.email} from CACHE (cachedAt: ${freshCachedRow.cachedAt.toIso8601String()})',
        );
        return profile;
      }
      throw appEx;
    }
  }
}
