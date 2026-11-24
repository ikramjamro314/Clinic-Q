import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../app/app_routes.dart';
import '../../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../../core/widgets/inputs/clinicq_text_field.dart';
import '../../auth_providers.dart';
import 'auth_toast.dart';

class ForgotPasswordForm extends ConsumerStatefulWidget {
  final String initialEmail;

  const ForgotPasswordForm({
    super.key,
    this.initialEmail = '',
  });

  @override
  ConsumerState<ForgotPasswordForm> createState() => _ForgotPasswordFormState();
}

class _ForgotPasswordFormState extends ConsumerState<ForgotPasswordForm> {
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
    if (widget.initialEmail.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(forgotPasswordViewModelProvider.notifier)
            .updateEmail(widget.initialEmail);
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      AuthToast.show(context, 'Please enter your email address.', isError: true);
      return;
    }

    final success = await ref
        .read(forgotPasswordViewModelProvider.notifier)
        .sendResetCode(email);

    if (!mounted) return;

    if (success) {
      AuthToast.show(
        context,
        'Recovery code sent to $email',
        isError: false,
      );
      context.push(AppRoutes.resetPasswordWithEmail(email: email));
    } else {
      final error = ref.read(forgotPasswordViewModelProvider).errorMessage;
      AuthToast.show(
        context,
        error ?? 'Failed to send recovery code. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forgotPasswordViewModelProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Title
        const Text(
          'Forgot Password',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        // Minimal subtitle
        const Text(
          'Enter your email to receive a recovery code',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 20),

        // Email Field
        const Text(
          'Email Address',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        ClinicQTextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          hintText: 'name@example.com',
          prefixIcon: Icons.email_outlined,
          fillColor: Colors.white,
          onChanged: (val) {
            ref
                .read(forgotPasswordViewModelProvider.notifier)
                .updateEmail(val);
          },
          onSubmitted: (_) => _handleSendCode(),
        ),
        const SizedBox(height: 20),

        // Action Button
        ClinicQButton(
          label: 'Send Recovery Code',
          onPressed: state.isLoading ? null : _handleSendCode,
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
