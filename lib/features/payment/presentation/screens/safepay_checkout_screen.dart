import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../core/widgets/buttons/clinicq_outlined_button.dart';
import '../../../../core/widgets/feedback/clinicq_countdown_timer.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../doctor/domain/entities/doctor_entity.dart';
import '../../domain/entities/payment_hold.dart';
import '../../domain/utils/payment_security_utils.dart';
import '../payment_providers.dart';

class SafepayCheckoutParams {
  final PaymentHold hold;
  final DoctorEntity doctor;

  const SafepayCheckoutParams({
    required this.hold,
    required this.doctor,
  });
}

/// Secure Hosted Checkout Screen powered by Safepay.
///
/// Complies with all project security and audit rules:
/// 1. Never logs checkout URLs or temporary passport tokens.
/// 2. Does NOT attach ClinicQ Bearer token to Safepay requests.
/// 3. Observes Safepay completion/error navigation and return/cancel paths.
/// 4. When completed -> redirects to status polling for token issuance.
/// 5. When cancelled -> releases the queue spot and returns cleanly.
class SafepayCheckoutScreen extends ConsumerStatefulWidget {
  final SafepayCheckoutParams params;

  const SafepayCheckoutScreen({
    super.key,
    required this.params,
  });

  @override
  ConsumerState<SafepayCheckoutScreen> createState() => _SafepayCheckoutScreenState();
}

class _SafepayCheckoutScreenState extends ConsumerState<SafepayCheckoutScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    final checkoutUrl = widget.params.hold.checkoutUrl;
    if (checkoutUrl == null || checkoutUrl.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _finishAndCheckStatus();
      });
      return;
    }

    debugPrint(
      '[SafepayCheckout] Initializing WebView (host=${Uri.tryParse(checkoutUrl)?.host}, path=${Uri.tryParse(checkoutUrl)?.path})',
    );

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            debugPrint('[SafepayCheckout] onPageStarted: ${PaymentSecurityUtils.sanitizeUrl(url)}');
            if (mounted) setState(() => _isLoading = true);
            _checkNavigationUrl(url);
          },
          onPageFinished: (url) {
            debugPrint('[SafepayCheckout] onPageFinished: ${PaymentSecurityUtils.sanitizeUrl(url)}');
            if (mounted) setState(() => _isLoading = false);
            _checkNavigationUrl(url);
          },
          onNavigationRequest: (request) {
            debugPrint('[SafepayCheckout] onNavigationRequest: ${PaymentSecurityUtils.sanitizeUrl(request.url)}');
            final shouldIntercept = _checkNavigationUrl(request.url);
            if (shouldIntercept) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    // Note: Do NOT add ClinicQ Authorization header to Safepay requests.
    // The checkout URL contains a temporary passport and must not be logged.
    _controller.loadRequest(Uri.parse(checkoutUrl));
  }

  bool _checkNavigationUrl(String url) {
    if (_hasRedirected) return true;

    final uri = Uri.tryParse(url);
    if (uri == null) return false;

    final path = uri.path.toLowerCase();

    // 1. Success completion routes (must check BEFORE /embedded filter):
    // Safepay mobile redirects to: /embedded/external/complete or /external/complete
    final isSafepayComplete = path.contains('/external/complete') ||
        (path.contains('/complete') && !path.contains('/components'));
    final isClinicQRedirect = path.endsWith('/payments/redirect') ||
        path.contains('/payments/redirect');

    if (isSafepayComplete || isClinicQRedirect) {
      debugPrint(
        '[SafepayCheckout] Payment completed navigation intercepted: ${PaymentSecurityUtils.sanitizeUrl(url)}',
      );
      _hasRedirected = true;
      _finishAndCheckStatus();
      return true;
    }

    // 2. Cancellation / Failure routes (must check BEFORE /embedded filter):
    // Safepay mobile redirects to: /embedded/external/cancel or /external/cancel or /external/error
    final isSafepayError = path.contains('/external/error') ||
        path.contains('/external/cancel') ||
        path.endsWith('/cancel');
    final isClinicQCancel = path.endsWith('/payments/cancel') ||
        path.contains('/payments/cancel');

    if (isSafepayError || isClinicQCancel) {
      debugPrint(
        '[SafepayCheckout] Payment cancelled navigation intercepted: ${PaymentSecurityUtils.sanitizeUrl(url)}',
      );
      _hasRedirected = true;
      _handlePaymentCancelled();
      return true;
    }

    // 3. Never intercept the root Safepay hosted checkout loading pages:
    if (path == '/embedded' ||
        path == '/embedded/' ||
        path == '/components' ||
        path == '/components/') {
      return false;
    }

    return false;
  }

  void _finishAndCheckStatus() {
    final tracker = widget.params.hold.tracker ?? '';
    // Navigate to status screen ONLY after completed checkout to receive token
    context.pushReplacement(
      '/payment/status?tracker=$tracker',
      extra: widget.params.doctor,
    );
  }

  Future<void> _handlePaymentCancelled({bool userInitiated = false}) async {
    final user = ref.read(authRepositoryProvider).getCurrentUser();
    if (user != null) {
      await ref.read(paymentRepositoryProvider).clearActiveHold(user.id);
      ref.read(paymentViewModelProvider.notifier).clearActiveHold(user.id);
    }

    if (!mounted) return;

    // Pop the checkout screen back to the token booking screen
    context.pop();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                userInitiated
                    ? 'Checkout cancelled. Your spot reservation has been released.'
                    : 'Payment was cancelled. Your spot reservation has been released.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<bool> _onWillPop() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 22),
        actionsPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: ClinicQColors.warningIcon),
            SizedBox(width: 8),
            Text(
              'Cancel Checkout?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ClinicQColors.textPrimary,
              ),
            ),
          ],
        ),
        content: const Text(
          'You have not completed payment. Do you want to cancel checkout and release your reserved queue spot?',
          style: TextStyle(
            fontSize: 13.5,
            color: ClinicQColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClinicQButton(
                  label: 'Cancel & Release Spot',
                  height: 44,
                  backgroundColor: const Color(0xFFEF4444),
                  onPressed: () => Navigator.pop(ctx, true),
                ),
                const SizedBox(height: 8),
                ClinicQOutlinedButton(
                  label: 'Continue Payment',
                  borderColor: ClinicQColors.cardBorder,
                  textColor: ClinicQColors.textSecondary,
                  height: 40,
                  onPressed: () => Navigator.pop(ctx, false),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (shouldExit == true) {
      await _handlePaymentCancelled(userInitiated: true);
      return false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: ClinicQColors.textPrimary),
            onPressed: _onWillPop,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Safepay Checkout',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ClinicQColors.textPrimary,
                ),
              ),
              Text(
                widget.params.hold.formattedEstimatedTime != null
                    ? 'PKR ${widget.params.hold.amountPkr} · ETA ${widget.params.hold.formattedEstimatedTime}'
                    : 'PKR ${widget.params.hold.amountPkr} · ${widget.params.doctor.name}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: ClinicQColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Center(
                child: ClinicQCountdownTimer(
                  targetTime: widget.params.hold.expiresAt,
                  label: '',
                  onExpired: () {
                    // Alert patient that reservation time elapsed
                  },
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // Prominent Non-Refundable Policy Notice on Payment Screen
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              color: const Color(0xFFFFFBEB),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Notice: Online payment of PKR ${widget.params.hold.amountPkr} is non-refundable once booked.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  WebViewWidget(controller: _controller),
                  if (_isLoading)
                    Container(
                      color: Colors.white.withValues(alpha: 0.9),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: ClinicQColors.primaryTeal,
                              strokeWidth: 3,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Connecting securely to Safepay...',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: ClinicQColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
