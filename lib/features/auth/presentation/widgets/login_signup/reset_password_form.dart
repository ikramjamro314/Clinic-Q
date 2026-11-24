import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../app/app_routes.dart';
import '../../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../../core/widgets/inputs/clinicq_text_field.dart';
import '../../auth_providers.dart';
import 'auth_toast.dart';

class ResetPasswordForm extends ConsumerStatefulWidget {
  final String email;

  const ResetPasswordForm({
    super.key,
    required this.email,
  });

  @override
  ConsumerState<ResetPasswordForm> createState() => _ResetPasswordFormState();
}

class _ResetPasswordFormState extends ConsumerState<ResetPasswordForm> {
  late final TextEditingController _codeController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;

  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  int _resendCooldownSeconds = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _startCooldownTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCooldownTimer() {
    setState(() => _resendCooldownSeconds = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldownSeconds > 0) {
        setState(() => _resendCooldownSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _handleResend() async {
    if (_resendCooldownSeconds > 0) return;

    final success = await ref
        .read(resetPasswordViewModelProvider.notifier)
        .resendCode(email: widget.email);

    if (!mounted) return;

    if (success) {
      _startCooldownTimer();
      AuthToast.show(
        context,
        'A new 6-digit recovery code has been sent.',
        isError: false,
      );
    } else {
      final error = ref.read(resetPasswordViewModelProvider).errorMessage;
      AuthToast.show(
        context,
        error ?? 'Failed to resend code. Please try again.',
        isError: true,
      );
    }
  }

  Future<void> _handleResetPassword() async {
    final code = _codeController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (code.length != 6) {
      AuthToast.show(context, 'Please enter the 6-digit recovery code.', isError: true);
      return;
    }
    if (newPassword.length < 6) {
      AuthToast.show(context, 'Password must be at least 6 characters long.', isError: true);
      return;
    }
    if (newPassword != confirmPassword) {
      AuthToast.show(context, 'Passwords do not match.', isError: true);
      return;
    }

    final notifier = ref.read(resetPasswordViewModelProvider.notifier);
    notifier.updateCode(code);
    notifier.updateNewPassword(newPassword);
    notifier.updateConfirmPassword(confirmPassword);

    final success = await notifier.resetPassword(email: widget.email);

    if (!mounted) return;

    if (success) {
      AuthToast.show(
        context,
        'Password restored successfully! Please log in.',
        isError: false,
      );
      context.go(AppRoutes.login);
    } else {
      final error = ref.read(resetPasswordViewModelProvider).errorMessage;
      AuthToast.show(
        context,
        error ?? 'Could not reset password. Please check your code and try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(resetPasswordViewModelProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Title
        const Text(
          'Reset Password',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),

        // Minimal Subtitle with recipient email
        RichText(
          text: TextSpan(
            text: 'Code sent to ',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 14,
            ),
            children: [
              TextSpan(
                text: widget.email,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 1. Recovery Code Field
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recovery Code',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            if (_resendCooldownSeconds > 0)
              Text(
                'Resend in ${_resendCooldownSeconds}s',
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              )
            else
              GestureDetector(
                onTap: _handleResend,
                child: const Text(
                  'Resend Code',
                  style: TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClinicQTextField(
          controller: _codeController,
          keyboardType: TextInputType.number,
          hintText: '123456',
          prefixIcon: Icons.pin_outlined,
          fillColor: Colors.white,
          textStyle: const TextStyle(
            letterSpacing: 4,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
          onChanged: (val) {
            ref
                .read(resetPasswordViewModelProvider.notifier)
                .updateCode(val);
          },
        ),
        const SizedBox(height: 16),

        // 2. New Password Field
        const Text(
          'New Password',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        ClinicQTextField(
          controller: _newPasswordController,
          obscureText: _obscureNewPassword,
          hintText: 'At least 6 characters',
          prefixIcon: Icons.lock_outline_rounded,
          fillColor: Colors.white,
          suffixIconWidget: IconButton(
            icon: Icon(
              _obscureNewPassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: const Color(0xFF94A3B8),
            ),
            onPressed: () {
              setState(() {
                _obscureNewPassword = !_obscureNewPassword;
              });
            },
          ),
          onChanged: (val) {
            ref
                .read(resetPasswordViewModelProvider.notifier)
                .updateNewPassword(val);
          },
        ),
        const SizedBox(height: 16),

        // 3. Confirm Password Field
        const Text(
          'Confirm Password',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        ClinicQTextField(
          controller: _confirmPasswordController,
          obscureText: _obscureConfirmPassword,
          hintText: 'Re-enter your new password',
          prefixIcon: Icons.lock_outline_rounded,
          fillColor: Colors.white,
          suffixIconWidget: IconButton(
            icon: Icon(
              _obscureConfirmPassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: const Color(0xFF94A3B8),
            ),
            onPressed: () {
              setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              });
            },
          ),
          onChanged: (val) {
            ref
                .read(resetPasswordViewModelProvider.notifier)
                .updateConfirmPassword(val);
          },
          onSubmitted: (_) => _handleResetPassword(),
        ),
        const SizedBox(height: 20),

        // 4. Restore Password Action Button
        ClinicQButton(
          label: 'Restore Password',
          onPressed: state.isLoading ? null : _handleResetPassword,
          isLoading: state.isLoading,
          backgroundColor: const Color(0xFF14B8A6),
          textColor: Colors.white,
          borderRadius: 12,
          height: 50,
        ),
      ],
    );
  }
}
