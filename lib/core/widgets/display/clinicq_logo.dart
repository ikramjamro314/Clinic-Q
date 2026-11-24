import 'package:flutter/material.dart';
import '../../../app/theme/clinic_q_colors.dart';

class ClinicQLogo extends StatelessWidget {
  const ClinicQLogo({
    super.key,
    this.size = 90.0,
    this.showText = false,
    this.textColor,
  });

  final double size;
  final bool showText;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final logoWidget = Image.asset(
      'assets/images/clinicq_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );

    if (showText) {
      final resolvedTextColor =
          textColor ??
          (isDark ? ClinicQColors.lightTeal : ClinicQColors.primaryTeal);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          logoWidget,
          SizedBox(height: size * 0.13),
          Text(
            'ClinicQ',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: resolvedTextColor,
              letterSpacing: 0.5,
            ),
          ),
        ],
      );
    }

    return logoWidget;
  }
}
