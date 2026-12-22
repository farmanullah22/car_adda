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
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.navProfile)),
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
                        (user?.fullName.isNotEmpty == true ? user!.fullName[0] : 'M').toUpperCase(),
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
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user?.fullName ?? s.appName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.goldenAccent,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  s.roleLabel(user?.role ?? 'monshi'),
                                  style: const TextStyle(
                                    color: AppColors.primaryNavy,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? '',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                          ),
                          Text(
                            '${user?.phone ?? ''} • ${s.cityName(user?.city ?? 'Mardan')}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                          ),
                          if (user?.licenseNumber.isNotEmpty == true)
                            Text(
                              '${s.t('لائسنس نمبر', 'License')}: ${user!.licenseNumber}',
                              style: const TextStyle(color: AppColors.goldenAccent, fontSize: 12, fontWeight: FontWeight.w700),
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
                      icon: Icons.translate_rounded,
                      title: s.languageLabel,
                      subtitle: s.isUrdu ? s.urduLabel : s.englishLabel,
                      onTap: () => ref.read(languageProvider.notifier).toggle(),
                    ),
                    const Divider(height: 1),
                    _ProfileTile(
                      icon: Icons.settings_outlined,
                      title: s.navSettings,
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
                    ),
                    const Divider(height: 1),
                    _ProfileTile(
                      icon: Icons.person_outline_rounded,
                      title: s.t('پروفائل میں ترمیم', 'Edit Profile'),
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.editProfile),
                    ),
                    const Divider(height: 1),
                    _ProfileTile(
                      icon: Icons.notifications_none_rounded,
                      title: s.t('اطلاعات', 'Notifications'),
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
                      icon: Icons.support_agent_rounded,
                      title: s.t('مدد اور رابطہ', 'Help & Support'),
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.helpSupport),
                    ),
                    const Divider(height: 1),
                    _ProfileTile(
                      icon: Icons.info_outline_rounded,
                      title: s.t('مردان اڈہ کے بارے میں', 'About Mardan Adda'),
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.aboutUs),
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
                label: Text(s.logout, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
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
  final String? subtitle;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.royalBlue),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle != null ? Text(subtitle!, style: const TextStyle(fontSize: 12)) : null,
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
