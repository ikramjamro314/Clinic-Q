import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/display/clinicq_avatar.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.userName,
    this.userAvatarUrl,
    this.onNotificationTap,
    this.onProfileTap,
    this.hasUnreadNotifications = true,
  });

  final String userName;
  final String? userAvatarUrl;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final bool hasUnreadNotifications;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: ClinicQColors.appBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Image.asset(
        'assets/images/clinicq_logo.png',
        height: 36,
        fit: BoxFit.contain,
      ),
      actions: [
        GestureDetector(
          onTap: onProfileTap,
          child: Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: ClinicQColors.inputBorderDefault,
                width: 1.5,
              ),
            ),
            child: ClinicQAvatar(
              imageUrl: userAvatarUrl,
              initials: userName.isNotEmpty ? userName[0] : 'U',
              radius: 16,
              backgroundColor: ClinicQColors.secondaryBackground,
              foregroundColor: ClinicQColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
