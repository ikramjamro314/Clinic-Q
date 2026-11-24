import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart' as ul;
import '../../../../app/app_routes.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/feedback/skeleton_box.dart';
import '../../../../core/widgets/feedback/clinicq_error_widget.dart';
import '../../../../core/widgets/feedback/offline_banner.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../auth/presentation/screens/profile_details_screen.dart';
import '../../../home/presentation/widgets/home_bottom_nav_bar.dart';
import '../profile_providers.dart';
import '../widgets/profile_menu_item.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isLoggingOut = false;

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await ref.read(profileViewModelProvider.notifier).signOut();
      if (mounted) {
        context.go(AppRoutes.login);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoggingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: ClinicQColors.tokenMissed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(profileViewModelProvider);
    final notifier = ref.read(profileViewModelProvider.notifier);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: ClinicQColors.appBackground,
          appBar: AppBar(
            title: Text(
              'Profile',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: ClinicQColors.textPrimary,
                fontSize: 18,
              ),
            ),
            backgroundColor: ClinicQColors.appBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            automaticallyImplyLeading: false,
          ),
          body: Column(
            children: [
              if (state.profile?.isFromCache ?? false)
                OfflineBanner(message: state.profile?.cacheError),
              Expanded(
                child: Builder(
                  builder: (context) {
                    // Skeleton loading state
                    if (state.isLoading && state.profile == null) {
                      return SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const SkeletonBox(
                                    width: 64,
                                    height: 64,
                                    borderRadius: 32,
                                  ),
                                  const SizedBox(width: 16),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: const [
                                      SkeletonBox(
                                        width: 130,
                                        height: 18,
                                        borderRadius: 4,
                                      ),
                                      SizedBox(height: 8),
                                      SkeletonBox(
                                        width: 150,
                                        height: 14,
                                        borderRadius: 4,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                              ...List.generate(
                                3,
                                (index) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: SkeletonBox(
                                    width: double.infinity,
                                    height: 110,
                                    borderRadius: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Profile Not Created State: Show profile creation screen directly
                    final hasProfile = ref.watch(hasProfileProvider);
                    final isNotCreated = state.profile == null &&
                        (hasProfile == false ||
                            state.errorMessage == null ||
                            state.errorMessage!.contains('NotFoundException') ||
                            state.errorMessage!.contains('404') ||
                            state.errorMessage!
                                .toLowerCase()
                                .contains('not found'));

                    if (isNotCreated) {
                      return const ProfileDetailsScreen(isFromProfileTab: true);
                    }

                    // Error State (network disconnect, etc.)
                    if (state.errorMessage != null && state.profile == null) {
                      return Center(
                        child: ClinicQErrorWidget(
                          message: state.errorMessage!,
                          onRetry: () => notifier.fetchProfile(),
                        ),
                      );
                    }

                    final profile = state.profile;
                    final initials = profile != null && profile.name.isNotEmpty
                        ? profile.name
                              .trim()
                              .split(' ')
                              .map((e) => e[0])
                              .take(2)
                              .join()
                              .toUpperCase()
                        : 'U';

                    final supportPhone =
                        dotenv.env['SUPPORT_PHONE'] ?? '+92 300 1234567';

                    return RefreshIndicator(
                      onRefresh: () async => notifier.fetchProfile(),
                      color: ClinicQColors.primaryTeal,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 12.0,
                        ),
                        children: [
                          // 1. User Header Card (Clean & Simple matching reference)
                          InkWell(
                            onTap: () => context.push('/profile/edit'),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(16.0),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 28,
                                    backgroundColor: const Color(0xFFF1F5F9),
                                    child: ClipOval(
                                      child: (profile?.photoUrl != null &&
                                              profile!.photoUrl!.isNotEmpty)
                                          ? Image.network(
                                              profile.photoUrl!,
                                              width: 56,
                                              height: 56,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error,
                                                      stackTrace) =>
                                                  _buildInitials(theme, initials),
                                              loadingBuilder: (context, child,
                                                  loadingProgress) {
                                                if (loadingProgress == null) {
                                                  return child;
                                                }
                                                return Center(
                                                  child: SizedBox(
                                                    width: 20,
                                                    height: 20,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2.0,
                                                      value: loadingProgress
                                                                  .expectedTotalBytes !=
                                                              null
                                                          ? loadingProgress
                                                                  .cumulativeBytesLoaded /
                                                              loadingProgress
                                                                  .expectedTotalBytes!
                                                          : null,
                                                      valueColor:
                                                          const AlwaysStoppedAnimation<
                                                              Color>(
                                                        ClinicQColors.primaryTeal,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            )
                                          : _buildInitials(theme, initials),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          profile?.name ?? 'User Name',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: ClinicQColors.textPrimary,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        const Text(
                                          'Personal information',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // 2. Section: Interests & Community
                          _buildSectionHeader('Interests & Community'),
                          _buildCardContainer(
                            children: [
                              ProfileMenuItem(
                                icon: Icons.bookmark_border_rounded,
                                title: 'Interest list',
                                onTap: () =>
                                    context.push('/profile/interest-list'),
                              ),
                              _buildDivider(),
                              ProfileMenuItem(
                                icon: Icons.people_outline_rounded,
                                title: 'Join the community',
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Community feature coming soon!',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),

                          // 3. Section: Support
                          _buildSectionHeader('Support'),
                          _buildCardContainer(
                            children: [
                              ProfileMenuItem(
                                icon: Icons.help_outline_rounded,
                                title: 'Frequently asked questions',
                                onTap: () => context.push('/profile/faq'),
                              ),
                              _buildDivider(),
                              ProfileMenuItem(
                                icon: Icons.phone_outlined,
                                title: 'Contact Support',
                                subtitle: supportPhone,
                                onTap: () => _launchPhoneDialer(
                                  context,
                                  supportPhone,
                                ),
                              ),
                            ],
                          ),

                          // 4. Section: Legal & Account
                          _buildSectionHeader('Legal & Account'),
                          _buildCardContainer(
                            children: [
                              ProfileMenuItem(
                                icon: Icons.article_outlined,
                                title: 'Terms and Policy',
                                onTap: () =>
                                    context.push('/profile/terms-and-policy'),
                              ),
                              _buildDivider(),
                              ProfileMenuItem(
                                icon: Icons.logout_rounded,
                                iconColor: const Color(0xFFEF4444),
                                title: 'Log out',
                                textColor: const Color(0xFFEF4444),
                                onTap: _isLoggingOut ? null : _handleLogout,
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: HomeBottomNavBar(
            currentIndex: 4,
            onTap: (index) {
              if (index == 0) {
                context.go(AppRoutes.clinics);
              } else if (index == 1) {
                context.go(AppRoutes.doctors);
              } else if (index == 2) {
                context.go(AppRoutes.home);
              } else if (index == 3) {
                context.go('/tracking/active');
              }
            },
          ),
        ),
        if (_isLoggingOut)
          Positioned.fill(
            child: AbsorbPointer(
              absorbing: true,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            strokeWidth: 3.0,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              ClinicQColors.primaryTeal,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Logging out...',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ClinicQColors.textPrimary,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 22, bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.labelMedium?.copyWith(
          color: const Color(0xFF64748B),
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCardContainer({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      thickness: 0.8,
      color: Color(0xFFF1F5F9),
      indent: 52,
      endIndent: 16,
    );
  }

  Widget _buildInitials(ThemeData theme, String initials) {
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          color: ClinicQColors.primaryTeal,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
    );
  }

  Future<void> _launchPhoneDialer(
      BuildContext context, String phoneNumber) async {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanNumber);
    try {
      if (await ul.canLaunchUrl(uri)) {
        await ul.launchUrl(uri, mode: ul.LaunchMode.externalApplication);
      } else {
        final fallback = await ul.launchUrl(uri);
        if (!fallback && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open phone dialer for $phoneNumber'),
              backgroundColor: ClinicQColors.tokenMissed,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open phone dialer: $e'),
            backgroundColor: ClinicQColors.tokenMissed,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }
}
