import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _animCtrl.forward();
    _loadRemembered();
  }

  Future<void> _loadRemembered() async {
    final saved = await ref.read(storageServiceProvider).getRememberedIdentifier();
    if (saved != null && saved.isNotEmpty && mounted) {
      _identifierCtrl.text = saved;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final strings = ref.read(stringsProvider);
    final ok = await ref.read(authProvider.notifier).login(
          identifier: _identifierCtrl.text,
          password: _passwordCtrl.text,
          rememberMe: _rememberMe,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.mainShell, (_) => false);
    } else {
      final err = ref.read(authProvider).error ?? strings.t('لاگ اِن ناکام ہو گیا', 'Login failed');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.error),
      );
    }
  }

  void _quickLogin(String email, String password) {
    _identifierCtrl.text = email;
    _passwordCtrl.text = password;
    _submit();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Widget _buildHeroPanel(BuildContext context, AppStrings s, {required bool isSplit}) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset('assets/images/mardan_adda.jpg', fit: BoxFit.cover),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryNavy.withValues(alpha: 0.62),
                  AppColors.primaryNavy.withValues(alpha: 0.95),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: isSplit,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, isSplit ? 32 : 42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: isSplit ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: AppColors.goldenAccent.withValues(alpha: 0.7)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.directions_bus_filled_rounded,
                              color: AppColors.goldenAccent,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.appName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: () => ref.read(languageProvider.notifier).toggle(),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.white.withValues(alpha: 0.14),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            icon: const Icon(Icons.translate_rounded, size: 16),
                            label: Text(
                              s.isUrdu ? 'English' : 'اردو',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.settings),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(alpha: 0.14),
                            ),
                            icon: const Icon(Icons.tune_rounded, color: Colors.white, size: 20),
                            tooltip: s.navSettings,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isSplit ? 36 : 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.goldenAccent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        s.staffOnlyBadge,
                        style: const TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${s.appName}\n${s.appSubtitle}',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            height: 1.25,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.staffPortalDesc,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.5,
                        fontSize: 13.5,
                      ),
                    ),
                    if (isSplit) ...[
                      const SizedBox(height: 28),
                      _HeroHighlightRow(
                        icon: Icons.admin_panel_settings_rounded,
                        text: s.t(
                          'منیجر: کل آمدنی، گاڑیاں، روٹس، عملہ اور اخراجات کا کنٹرول',
                          'Manager: Fleet, routes, staff accounts, and hisab-kitab',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _HeroHighlightRow(
                        icon: Icons.confirmation_number_rounded,
                        text: s.t(
                          'منشی: کاؤنٹر ٹکٹ، باری لسٹ، نقد وصولی اور پرچی',
                          'Monshi: Counter booking, departure queue, cash & parchi',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _HeroHighlightRow(
                        icon: Icons.local_shipping_rounded,
                        text: s.t(
                          'ڈرائیور: تفویض کردہ ٹرپس، مسافر فہرست اور سفر کے اخراجات',
                          'Driver: Assigned trips, passenger manifest & trip expenses',
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthForm(BuildContext context, AuthState authState, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FadeTransition(
      opacity: _fadeAnim,
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.staffPortalTitle,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                s.staffAccountNote,
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _identifierCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username, AutofillHints.email],
                decoration: InputDecoration(
                  labelText: s.identifierLabel,
                  hintText: s.identifierHint,
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? s.invalidIdentifier : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: s.passwordLabel,
                  hintText: '••••••',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (v) => (v == null || v.length < 6) ? s.invalidPassword : null,
              ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      activeColor: AppColors.royalBlue,
                      onChanged: (v) => setState(() => _rememberMe = v ?? true),
                    ),
                    Text(s.rememberMe, style: const TextStyle(fontSize: 13)),
                  ],
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.forgotPassword),
                  child: Text(
                    s.forgotPassword,
                    style: const TextStyle(
                      color: AppColors.royalBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppPrimaryButton(
              label: s.signIn,
              isLoading: authState.isLoading,
              onPressed: _submit,
              icon: Icons.login_rounded,
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.signup),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: Text(s.t('نئے عملے / ڈرائیور کی رجسٹریشن (اڈہ کوڈ)', 'Register Staff / Driver with Adda Code')),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.royalBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.royalBlue.withValues(alpha: 0.22)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.badge_rounded, color: AppColors.royalBlue, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.quickStaffDemo,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.t(
                      'بغیر سرور (آف لائن UI ڈیمو) اور لائیو سرور دونوں پر فوری لاگ اِن',
                      'Works instantly both offline (UI demo) & with live backend',
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StaffQuickChip(
                        label: '${s.roleLabel('manager')} (Manager)',
                        icon: Icons.admin_panel_settings_rounded,
                        color: AppColors.primaryNavy,
                        onTap: authState.isLoading
                            ? null
                            : () => _quickLogin('manager@mardanadda.pk', 'Manager@12345'),
                      ),
                      _StaffQuickChip(
                        label: '${s.roleLabel('monshi')} (Monshi)',
                        icon: Icons.receipt_long_rounded,
                        color: AppColors.royalBlue,
                        onTap: authState.isLoading
                            ? null
                            : () => _quickLogin('monshi@mardanadda.pk', 'Monshi@12345'),
                      ),
                      _StaffQuickChip(
                        label: '${s.roleLabel('driver')} (Driver)',
                        icon: Icons.directions_bus_rounded,
                        color: const Color(0xFF0F766E),
                        onTap: authState.isLoading
                            ? null
                            : () => _quickLogin('driver@mardanadda.pk', 'Driver@12345'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black.withValues(alpha: 0.22) : Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.royalBlue.withValues(alpha: 0.16)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('ڈیمو یوزرنیم اور پاس ورڈ:', 'Dummy Credentials (Tap chip above or type):'),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        const SelectableText(
                          'Manager: manager@mardanadda.pk  /  Manager@12345\n'
                          'Monshi:  monshi@mardanadda.pk   /  Monshi@12345\n'
                          'Driver:  driver@mardanadda.pk   /  Driver@12345',
                          style: TextStyle(fontSize: 11, fontFamily: 'monospace', height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final s = ref.watch(stringsProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Expanded(flex: 5, child: SizedBox.expand(child: _buildHeroPanel(context, s, isSplit: true))),
            Expanded(
              flex: 6,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(40),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: _buildAuthForm(context, authState, s),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeroPanel(context, s, isSplit: false)),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -22),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                child: ResponsiveCenter(
                  maxWidth: 520,
                  child: _buildAuthForm(context, authState, s),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffQuickChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StaffQuickChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 12)),
      onPressed: onTap,
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      backgroundColor: color.withValues(alpha: 0.08),
    );
  }
}

class _HeroHighlightRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HeroHighlightRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.goldenAccent, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13),
          ),
        ),
      ],
    );
  }
}
