import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/responsive_layout.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 780,
          child: Column(
            children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.navyHeroGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.goldenAccent,
                  child: Text(
                    (user?.fullName.isNotEmpty == true ? user!.fullName[0] : 'U').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Guest Traveler',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                      ),
                      Text(
                        '${user?.phone ?? ''} • ${user?.city ?? 'Pakistan'}',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.editProfile),
                  icon: const Icon(Icons.edit_rounded, color: AppColors.goldenAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                _ProfileTile(
                  icon: Icons.person_outline_rounded,
                  title: 'Edit Profile',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.editProfile),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.history_rounded,
                  title: 'Travel History',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.travelHistory),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.credit_card_rounded,
                  title: 'Payment Methods',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.paymentMethods),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.notifications),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _ProfileTile(
                  icon: Icons.settings_outlined,
                  title: 'Settings & Theme',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.support_agent_rounded,
                  title: 'Help & Support',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.helpSupport),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About Us',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.aboutUs),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.description_outlined,
                  title: 'Terms & Conditions',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.terms),
                ),
                const Divider(height: 1),
                _ProfileTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.privacy),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
            },
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            label: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileTile({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.royalBlue),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
