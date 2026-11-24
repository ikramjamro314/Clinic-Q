import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth_providers.dart';

// ── Forgot Password (Send OTP) State & Notifier ──────────────────────────────

class ForgotPasswordState {
  final String email;
  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  const ForgotPasswordState({
    this.email = '',
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  bool get isEmailValid {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email.trim());
  }

  ForgotPasswordState copyWith({
    String? email,
    bool? isLoading,
    String? errorMessage,
    bool? isSuccess,
  }) {
    return ForgotPasswordState(
      email: email ?? this.email,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class ForgotPasswordNotifier extends Notifier<ForgotPasswordState> {
  @override
  ForgotPasswordState build() {
    return const ForgotPasswordState();
  }

  void updateEmail(String email) {
    state = state.copyWith(email: email, errorMessage: null, isSuccess: false);
  }

  Future<bool> sendResetCode([String? overrideEmail]) async {
    final targetEmail = (overrideEmail ?? state.email).trim();
    if (targetEmail.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your email address.');
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);

    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.sendPasswordResetOtp(email: targetEmail);
      state = state.copyWith(
        email: targetEmail,
        isLoading: false,
        isSuccess: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst(RegExp(r'^Exception:\s*'), ''),
      );
      return false;
    }
  }

  void reset() {
    state = const ForgotPasswordState();
  }
}

// ── Reset Password (Verify OTP + Set Password) State & Notifier ─────────────

class ResetPasswordState {
  final String code;
  final String newPassword;
  final String confirmPassword;
  final bool obscureNewPassword;
  final bool obscureConfirmPassword;
  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  const ResetPasswordState({
    this.code = '',
    this.newPassword = '',
    this.confirmPassword = '',
    this.obscureNewPassword = true,
    this.obscureConfirmPassword = true,
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  bool get isCodeValid => code.trim().length == 6;

  bool get isPasswordValid => newPassword.length >= 6;

  bool get doPasswordsMatch =>
      newPassword.isNotEmpty && newPassword == confirmPassword;

  bool get isValid => isCodeValid && isPasswordValid && doPasswordsMatch;

  ResetPasswordState copyWith({
    String? code,
    String? newPassword,
    String? confirmPassword,
    bool? obscureNewPassword,
    bool? obscureConfirmPassword,
    bool? isLoading,
    String? errorMessage,
    bool? isSuccess,
  }) {
    return ResetPasswordState(
      code: code ?? this.code,
      newPassword: newPassword ?? this.newPassword,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      obscureNewPassword: obscureNewPassword ?? this.obscureNewPassword,
      obscureConfirmPassword:
          obscureConfirmPassword ?? this.obscureConfirmPassword,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class ResetPasswordNotifier extends Notifier<ResetPasswordState> {
  @override
  ResetPasswordState build() {
    return const ResetPasswordState();
  }

  void updateCode(String code) {
    state = state.copyWith(code: code, errorMessage: null);
  }

  void updateNewPassword(String password) {
    state = state.copyWith(newPassword: password, errorMessage: null);
  }

  void updateConfirmPassword(String password) {
    state = state.copyWith(confirmPassword: password, errorMessage: null);
  }

  void toggleObscureNewPassword() {
    state = state.copyWith(obscureNewPassword: !state.obscureNewPassword);
  }

  void toggleObscureConfirmPassword() {
    state = state.copyWith(obscureConfirmPassword: !state.obscureConfirmPassword);
  }

  Future<bool> resetPassword({required String email}) async {
    final trimmedCode = state.code.trim();
    if (trimmedCode.length != 6) {
      state = state.copyWith(errorMessage: 'Please enter the 6-digit recovery code.');
      return false;
    }
    if (state.newPassword.length < 6) {
      state = state.copyWith(errorMessage: 'Password must be at least 6 characters.');
      return false;
    }
    if (state.newPassword != state.confirmPassword) {
      state = state.copyWith(errorMessage: 'Passwords do not match.');
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null, isSuccess: false);

    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.resetPasswordWithOtp(
        email: email.trim(),
        code: trimmedCode,
        newPassword: state.newPassword,
      );
      state = state.copyWith(isLoading: false, isSuccess: true);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst(RegExp(r'^Exception:\s*'), ''),
      );
      return false;
    }
  }

  Future<bool> resendCode({required String email}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.sendPasswordResetOtp(email: email.trim());
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst(RegExp(r'^Exception:\s*'), ''),
      );
      return false;
    }
  }

  void reset() {
    state = const ResetPasswordState();
  }
}
