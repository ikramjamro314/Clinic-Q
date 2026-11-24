import 'dart:io';
import 'package:clinic_q/features/home/presentation/home_providers.dart';
import 'package:clinic_q/push_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/domain/entities/user_profile.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../../core/error/app_exception.dart';

class ProfileState {
  final UserProfile? profile;
  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;
  final bool isUploadingPhoto;
  final String? uploadErrorMessage;

  const ProfileState({
    this.profile,
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
    this.isUploadingPhoto = false,
    this.uploadErrorMessage,
  });

  ProfileState copyWith({
    UserProfile? profile,
    bool? isLoading,
    String? errorMessage,
    bool? isSuccess,
    bool? isUploadingPhoto,
    String? uploadErrorMessage,
  }) {
    return ProfileState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
      isUploadingPhoto: isUploadingPhoto ?? this.isUploadingPhoto,
      uploadErrorMessage: uploadErrorMessage,
    );
  }
}

class ProfileViewModel extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    Future.microtask(fetchProfile);
    return const ProfileState();
  }

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final profile = await ref.read(authRepositoryProvider).getProfile();
      if (!ref.mounted) return;
      state = state.copyWith(profile: profile, isLoading: false);
      ref.read(hasProfileProvider.notifier).setState(true);
    } catch (e) {
      if (!ref.mounted) return;
      final isNotFound = e is NotFoundException ||
          e.toString().contains('NotFoundException') ||
          e.toString().contains('404') ||
          e.toString().toLowerCase().contains('not found');
      if (isNotFound) {
        ref.read(hasProfileProvider.notifier).setState(false);
        state = state.copyWith(profile: null, isLoading: false, errorMessage: null);
        return;
      }
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String gender,
    required String dateOfBirth,
    required String email,
    required String phone,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isSuccess: false,
    );
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final currentUser = authRepo.getCurrentUser();
      if (currentUser == null) throw Exception('No logged-in user');

      await authRepo.createOrUpdateProfile(
        name: name,
        gender: gender,
        dob: dateOfBirth,
        email: email,
        userId: currentUser.id,
        phone: phone.trim(),
        photoUrl: state.profile?.photoUrl,
      );

      if (!ref.mounted) return false;

      // Re-fetch profile to load updated cached data
      final updatedProfile = await ref
          .read(authRepositoryProvider)
          .getProfile();
      
      if (!ref.mounted) return true;

      state = state.copyWith(
        profile: updatedProfile,
        isLoading: false,
        isSuccess: true,
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  Future<bool> uploadProfilePhoto(File imageFile) async {
    state = state.copyWith(
      isUploadingPhoto: true,
      uploadErrorMessage: null,
    );
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final currentUser = authRepo.getCurrentUser();
      final patientId = state.profile?.id.isNotEmpty == true
          ? state.profile!.id
          : currentUser?.id;

      if (patientId == null || patientId.isEmpty) {
        throw Exception('Patient identifier not found. Please log in again.');
      }

      final publicUrl = await authRepo.uploadProfilePicture(
        patientId: patientId,
        imageFile: imageFile,
      );

      // Re-fetch profile to load updated cached data from remote/cache
      UserProfile? updatedProfile;
      try {
        updatedProfile = await authRepo.getProfile();
      } catch (e) {
        debugPrint('[ProfileViewModel] fetch after upload warning: $e');
      }

      if (!ref.mounted) return true;

      final resolvedProfile = (updatedProfile ?? state.profile)?.copyWith(
        photoUrl: publicUrl,
      );

      state = state.copyWith(
        profile: resolvedProfile,
        isUploadingPhoto: false,
        uploadErrorMessage: null,
      );

      // Notify and refresh home screen avatar
      ref.invalidate(homeViewModelProvider);

      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      final message = _extractErrorMessage(e);
      state = state.copyWith(
        isUploadingPhoto: false,
        uploadErrorMessage: message,
      );
      return false;
    }
  }

  String _extractErrorMessage(dynamic error) {
    if (error is NetworkException) {
      return error.message;
    }
    if (error is AppException) {
      return error.message;
    }
    final str = error.toString();
    if (str.toLowerCase().contains('socket') ||
        str.toLowerCase().contains('failed host lookup') ||
        str.toLowerCase().contains('network') ||
        str.toLowerCase().contains('connection')) {
      return 'No internet connection. Please check your network and try again.';
    }
    return str.replaceAll('Exception: ', '');
  }

  Future<void> signOut() async {
    try {
      await PushService.unregisterToken();
    } catch (e) {
      debugPrint('[ProfileViewModel] PushService.unregisterToken error: $e');
    }
    await ref.read(authRepositoryProvider).signOut();
    if (!ref.mounted) return;
    ref.read(hasProfileProvider.notifier).setState(null);
    state = const ProfileState();
    ref.invalidate(homeViewModelProvider);
  }
}
