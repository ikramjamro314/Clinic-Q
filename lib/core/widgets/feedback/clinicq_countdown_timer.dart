import 'dart:async';
import 'package:flutter/material.dart';
import '../../../app/theme/clinic_q_colors.dart';

/// Reusable countdown timer widget that counts down to a given [targetTime].
/// Never uses a hardcoded timer, always respects server-provided [targetTime].
class ClinicQCountdownTimer extends StatefulWidget {
  final DateTime targetTime;
  final VoidCallback? onExpired;
  final String label;

  const ClinicQCountdownTimer({
    super.key,
    required this.targetTime,
    this.onExpired,
    this.label = 'Holding slot for',
  });

  @override
  State<ClinicQCountdownTimer> createState() => _ClinicQCountdownTimerState();
}

class _ClinicQCountdownTimerState extends State<ClinicQCountdownTimer> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _calculateRemaining();
    });
  }

  void _calculateRemaining() {
    final now = DateTime.now();
    final diff = widget.targetTime.difference(now);
    if (diff.isNegative || diff.inSeconds <= 0) {
      _remaining = Duration.zero;
      _timer?.cancel();
      if (mounted) {
        setState(() {});
        widget.onExpired?.call();
      }
    } else {
      if (mounted) {
        setState(() {
          _remaining = diff;
        });
      }
    }
  }

  @override
  void didUpdateWidget(ClinicQCountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetTime != widget.targetTime) {
      _calculateRemaining();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _calculateRemaining();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds.remainder(60)).toString().padLeft(2, '0');
    final isUrgent = _remaining.inSeconds <= 60 && _remaining.inSeconds > 0;
    final isExpired = _remaining.inSeconds <= 0;

    final badgeColor = isExpired
        ? ClinicQColors.errorBackground
        : isUrgent
            ? ClinicQColors.warningBackground
            : ClinicQColors.primaryTeal.withOpacity(0.08);

    final textColor = isExpired
        ? ClinicQColors.errorText
        : isUrgent
            ? ClinicQColors.warningText
            : ClinicQColors.primaryTeal;

    final iconColor = isExpired
        ? ClinicQColors.errorIcon
        : isUrgent
            ? ClinicQColors.warningIcon
            : ClinicQColors.primaryTeal;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isExpired
              ? ClinicQColors.errorBorder.withOpacity(0.4)
              : isUrgent
                  ? ClinicQColors.warningBorder.withOpacity(0.5)
                  : ClinicQColors.primaryTeal.withOpacity(0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Text(
            widget.label.isNotEmpty ? '${widget.label}: ' : '',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          Text(
            isExpired ? 'Expired' : '$minutes:$seconds',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFamily: 'monospace',
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
