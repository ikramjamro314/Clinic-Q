import 'package:flutter_test/flutter_test.dart';
import 'package:clinic_q/features/auth/presentation/viewmodels/forgot_password_view_model.dart';

void main() {
  group('ForgotPasswordState Validation Tests', () {
    test('isEmailValid returns false for empty or malformed emails', () {
      const state1 = ForgotPasswordState(email: '');
      expect(state1.isEmailValid, isFalse);

      const state2 = ForgotPasswordState(email: 'invalid-email');
      expect(state2.isEmailValid, isFalse);

      const state3 = ForgotPasswordState(email: 'user@');
      expect(state3.isEmailValid, isFalse);
    });

    test('isEmailValid returns true for valid emails', () {
      const state = ForgotPasswordState(email: 'patient@example.com');
      expect(state.isEmailValid, isTrue);
    });
  });

  group('ResetPasswordState Validation Tests', () {
    test('isCodeValid requires exactly 6 characters', () {
      const stateShort = ResetPasswordState(code: '12345');
      expect(stateShort.isCodeValid, isFalse);

      const stateLong = ResetPasswordState(code: '1234567');
      expect(stateLong.isCodeValid, isFalse);

      const stateValid = ResetPasswordState(code: '123456');
      expect(stateValid.isCodeValid, isTrue);
    });

    test('isPasswordValid requires at least 6 characters', () {
      const stateShort = ResetPasswordState(newPassword: '12345');
      expect(stateShort.isPasswordValid, isFalse);

      const stateValid = ResetPasswordState(newPassword: 'password123');
      expect(stateValid.isPasswordValid, isTrue);
    });

    test('doPasswordsMatch checks equality between new and confirm password', () {
      const stateMismatch = ResetPasswordState(
        newPassword: 'password123',
        confirmPassword: 'password456',
      );
      expect(stateMismatch.doPasswordsMatch, isFalse);

      const stateMatch = ResetPasswordState(
        newPassword: 'password123',
        confirmPassword: 'password123',
      );
      expect(stateMatch.doPasswordsMatch, isTrue);
    });

    test('isValid is true only when all fields are valid and match', () {
      const stateValid = ResetPasswordState(
        code: '654321',
        newPassword: 'securePassword1',
        confirmPassword: 'securePassword1',
      );
      expect(stateValid.isValid, isTrue);

      const stateInvalid = ResetPasswordState(
        code: '65432',
        newPassword: 'securePassword1',
        confirmPassword: 'securePassword1',
      );
      expect(stateInvalid.isValid, isFalse);
    });
  });
}
