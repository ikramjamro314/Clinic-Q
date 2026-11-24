import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinic_q/features/auth/domain/entities/user_profile.dart';
import 'package:clinic_q/features/auth/data/models/user_profile_model.dart';

void main() {
  group('UserProfile photoUrl tests', () {
    test('UserProfileModel should correctly deserialize photoUrl from json variants', () {
      final json1 = {
        'id': 'pat_123',
        'name': 'John Doe',
        'role': 'patient',
        'email': 'john@example.com',
        'photoUrl': 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg',
        'isAccountVerified': true,
      };

      final profile1 = UserProfileModel.fromJson(json1);
      expect(profile1.photoUrl, 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg');
      expect(profile1.avatarUrl, 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg');

      final json2 = {
        'id': 'pat_123',
        'name': 'John Doe',
        'role': 'patient',
        'email': 'john@example.com',
        'photo_url': 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg',
        'isAccountVerified': true,
      };

      final profile2 = UserProfileModel.fromJson(json2);
      expect(profile2.photoUrl, 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg');

      final json3 = {
        'id': 'pat_123',
        'name': 'John Doe',
        'role': 'patient',
        'email': 'john@example.com',
        'avatar_url': 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg',
        'isAccountVerified': true,
      };

      final profile3 = UserProfileModel.fromJson(json3);
      expect(profile3.photoUrl, 'https://storage.supabase.co/avatars/patient/pat_123/avatar.jpg');
    });

    test('UserProfile copyWith updates photoUrl correctly', () {
      const profile = UserProfile(
        id: '1',
        name: 'Jane Doe',
        role: 'patient',
        email: 'jane@example.com',
        isAccountVerified: true,
      );

      expect(profile.photoUrl, isNull);

      final updated = profile.copyWith(
        photoUrl: 'https://example.com/patient/1/avatar.jpg',
      );

      expect(updated.photoUrl, 'https://example.com/patient/1/avatar.jpg');
      expect(updated.avatarUrl, 'https://example.com/patient/1/avatar.jpg');
    });
  });
}

