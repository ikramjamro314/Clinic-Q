import 'package:flutter/material.dart';
import '../../../app/theme/clinic_q_colors.dart';

enum AlertBannerType { info, warning, error, success }

/// Reusable banner for announcements, hold expiration alerts, and clinic notices.
class ClinicQAlertBanner extends StatelessWidget {
  final String title;
  final String message;
  final AlertBannerType type;
  final IconData? icon;
  final Widget? action;

  const ClinicQAlertBanner({
    super.key,
    required this.title,
    required this.message,
    this.type = AlertBannerType.info,
    this.icon,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color border;
    Color iconColor;
    Color titleColor;
    Color textColor;
    IconData defaultIcon;

    switch (type) {
      case AlertBannerType.info:
        bg = ClinicQColors.infoBackground;
        border = ClinicQColors.infoBorder;
        iconColor = ClinicQColors.infoIcon;
        titleColor = ClinicQColors.infoText;
        textColor = ClinicQColors.textSecondary;
        defaultIcon = Icons.info_outline_rounded;
        break;
      case AlertBannerType.warning:
        bg = ClinicQColors.warningBackground;
        border = ClinicQColors.warningBorder;
        iconColor = ClinicQColors.warningIcon;
        titleColor = ClinicQColors.warningText;
        textColor = ClinicQColors.warningText;
        defaultIcon = Icons.warning_amber_rounded;
        break;
      case AlertBannerType.error:
        bg = ClinicQColors.errorBackground;
        border = ClinicQColors.errorBorder;
        iconColor = ClinicQColors.errorIcon;
        titleColor = ClinicQColors.errorText;
        textColor = ClinicQColors.errorText;
        defaultIcon = Icons.error_outline_rounded;
        break;
      case AlertBannerType.success:
        bg = ClinicQColors.successBackground;
        border = ClinicQColors.successBorder;
        iconColor = ClinicQColors.successIcon;
        titleColor = ClinicQColors.successText;
        textColor = ClinicQColors.successText;
        defaultIcon = Icons.check_circle_outline_rounded;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border.withOpacity(0.35), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon ?? defaultIcon, size: 20, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerRight, child: action!),
          ],
        ],
      ),
    );
  }
}
