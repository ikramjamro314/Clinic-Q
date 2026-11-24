import 'package:flutter/foundation.dart';

@immutable
class DoctorItem {
  final String id;
  final String name;
  final String specialty;
  final double rating;
  final String? avatarUrl;
  final bool isAvailable;

  const DoctorItem({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    this.avatarUrl,
    this.isAvailable = true,
  });
}

@immutable
class ClinicItem {
  final String id;
  final String name;
  final String address;
  final String? imageUrl;
  final double rating;

  const ClinicItem({
    required this.id,
    required this.name,
    required this.address,
    this.imageUrl,
    this.rating = 4.8,
  });
}

@immutable
class HomeBannerData {
  final String badgeText;
  final String title;
  final String patientCountText;

  const HomeBannerData({
    required this.badgeText,
    required this.title,
    required this.patientCountText,
  });
}

@immutable
class HomeState {
  final bool isLoading;
  final String? errorMessage;
  final String userName;
  final String? userAvatarUrl;
  final HomeBannerData? bannerData;
  final List<DoctorItem> doctors;
  final List<ClinicItem> clinics;
  final int selectedNavIndex;
  final bool isFromCache;

  const HomeState({
    this.isLoading = false,
    this.errorMessage,
    this.userName = '',
    this.userAvatarUrl,
    this.bannerData,
    this.doctors = const [],
    this.clinics = const [],
    this.selectedNavIndex = 2, // 2 is Home tab
    this.isFromCache = false,
  });

  HomeState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? userName,
    String? userAvatarUrl,
    HomeBannerData? bannerData,
    List<DoctorItem>? doctors,
    List<ClinicItem>? clinics,
    int? selectedNavIndex,
    bool? isFromCache,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      userName: userName ?? this.userName,
      userAvatarUrl: userAvatarUrl ?? this.userAvatarUrl,
      bannerData: bannerData ?? this.bannerData,
      doctors: doctors ?? this.doctors,
      clinics: clinics ?? this.clinics,
      selectedNavIndex: selectedNavIndex ?? this.selectedNavIndex,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }
}
