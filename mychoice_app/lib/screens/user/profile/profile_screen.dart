import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:mychoice_app/core/localization/app_strings.dart';
import 'package:provider/provider.dart';

import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_navigation.dart';
import '../../../core/widgets/mobile_background.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Delete Account?')),
        content: Text(
          dialogContext.tr(
            'Your account and all associated decision data will be permanently deleted. '
            'This action cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error80),
            child: Text(dialogContext.tr('Delete Account')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    await auth.deleteAccount();
    if (!context.mounted) return;

    if (auth.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(auth.error!)));
      return;
    }

    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  void _onNavigationSelected(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed('/dashboard');
      case 1:
        Navigator.of(context).pushNamed('/create-decision');
      case 2:
        Navigator.of(context).pushNamed('/insight');
      case 3:
        Navigator.of(context).pushNamed('/history');
      case 4:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return MobileBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            context.tr('My Profile'),
            style: AppTypography.appBarTitle,
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          children: [
            const Center(
              child: CircleAvatar(
                radius: 42,
                backgroundColor: AppColors.primary20,
                child: Icon(
                  Icons.person,
                  size: 44,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Text(
                user?.name ?? '',
                style: AppTypography.sectionInnerTitle,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Center(child: Text(user?.email ?? '', style: AppTypography.small)),
            const SizedBox(height: AppSpacing.xl),
            _ProfileSection(
              title: context.tr('ACCOUNT'),
              children: [
                _ProfileOption(
                  icon: Icons.person_outline,
                  title: context.tr('Personal Information'),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed('/profile/personal-information'),
                ),
                _ProfileOption(
                  icon: Icons.shield_outlined,
                  title: context.tr('Security'),
                  onTap: () =>
                      Navigator.of(context).pushNamed('/profile/security'),
                ),
                _ProfileOption(
                  icon: Icons.workspace_premium_outlined,
                  title: context.tr('Premium Plan'),
                  onTap: () =>
                      Navigator.of(context).pushNamed('/profile/premium-plan'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _ProfileSection(
              title: context.tr('PREFERENCES'),
              children: [
                _ProfileOption(
                  icon: Icons.notifications_outlined,
                  title: context.tr('Notification'),
                  onTap: () =>
                      Navigator.of(context).pushNamed('/profile/notifications'),
                ),
                _ProfileOption(
                  icon: Icons.translate,
                  title: context.tr('Language'),
                  onTap: () =>
                      Navigator.of(context).pushNamed('/profile/language'),
                ),
                _UnavailableProfileOption(
                  icon: Icons.palette_outlined,
                  title: context.tr('Appearance'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _ProfileSection(
              title: context.tr('DATA & PRIVACY'),
              children: [
                _ProfileOption(
                  icon: Icons.analytics_outlined,
                  title: context.tr('My Decision Data'),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed('/profile/my-decision-data'),
                ),
                _ProfileOption(
                  icon: Icons.delete_outline,
                  title: context.tr('Delete Account'),
                  iconColor: AppColors.error80,
                  onTap: () => _deleteAccount(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: TextButton.icon(
                onPressed: () async {
                  final auth = context.read<AuthProvider>();
                  await auth.logout();
                  if (!context.mounted) return;
                  if (auth.error != null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(auth.error!)));
                    return;
                  }
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil('/login', (route) => false);
                },
                icon: const Icon(Icons.logout, color: AppColors.error80),
                label: Text(
                  context.tr('Log out'),
                  style: AppTypography.buttonMedium.copyWith(
                    color: AppColors.error80,
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomNavigation(
          selectedIndex: 4,
          onSelected: (index) => _onNavigationSelected(context, index),
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            title,
            style: AppTypography.extraSmallSemibold.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          ),
          child: Column(
            // Setiap ListTile dibungkus Material agar background dan ink splash
            // ListTile tidak tersembunyi oleh DecoratedBox induk (menghindari
            // peringatan framework yang bisa gagalkan tes widget).
            children: children.map((child) => Material(child: child)).toList(),
          ),
        ),
      ],
    );
  }
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = AppColors.primaryDark,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor, size: AppSpacing.iconSm),
      title: Text(title, style: AppTypography.small),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      dense: true,
    );
  }
}

class _UnavailableProfileOption extends StatelessWidget {
  const _UnavailableProfileOption({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: AppColors.primaryDark,
        size: AppSpacing.iconSm,
      ),
      title: Text(title, style: AppTypography.small),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      dense: true,
    );
  }
}
