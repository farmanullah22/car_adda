import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _identifierCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  int _step = 0; // 0: request OTP, 1: verify OTP, 2: reset password
  bool _loading = false;
  String? _devOtpHint;

  Future<void> _requestOtp() async {
    if (_identifierCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.post('/auth/forgot-password', data: {
        'identifier': _identifierCtrl.text.trim(),
      });
      final preview = res.data['data']['devOtpPreview']?.toString();
      setState(() {
        _devOtpHint = preview;
        _step = 1;
        _loading = false;
      });
    } catch (e) {
      if (client.parseError(e).code == 'NETWORK_UNREACHABLE') {
        setState(() {
          _devOtpHint = '123456';
          _step = 1;
          _loading = false;
        });
        return;
      }
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.trim().length != 6) return;
    setState(() => _loading = true);
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.post('/auth/verify-otp', data: {
        'identifier': _identifierCtrl.text.trim(),
        'otp': _otpCtrl.text.trim(),
      });
      setState(() {
        _step = 2;
        _loading = false;
      });
    } catch (e) {
      if (client.parseError(e).code == 'NETWORK_UNREACHABLE' && _otpCtrl.text.trim() == '123456') {
        setState(() {
          _step = 2;
          _loading = false;
        });
        return;
      }
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _resetPassword() async {
    if (_newPassCtrl.text.length < 6) return;
    setState(() => _loading = true);
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.post('/auth/reset-password', data: {
        'identifier': _identifierCtrl.text.trim(),
        'otp': _otpCtrl.text.trim(),
        'newPassword': _newPassCtrl.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset successfully. Please sign in.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (client.parseError(e).code == 'NETWORK_UNREACHABLE') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Demo password reset complete. Sign in with any Demo Account.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
        return;
      }
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('پاس ورڈ تبدیل کریں', 'Reset Password'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ResponsiveCenter(
          maxWidth: 520,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Row(
              children: List.generate(3, (i) {
                final active = i <= _step;
                return Expanded(
                  child: Container(
                    height: 5,
                    margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                    decoration: BoxDecoration(
                      color: active ? AppColors.royalBlue : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            if (_step == 0) ...[
              Text(
                s.forgotPassword,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(s.t(
                '6 ہندسوں کا OTP حاصل کرنے کے لیے اپنا ای میل یا فون نمبر درج کریں۔',
                'Enter your registered email or phone number to receive a 6-digit OTP.',
              )),
              const SizedBox(height: 20),
              TextField(
                controller: _identifierCtrl,
                decoration: InputDecoration(
                  labelText: s.identifierLabel,
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                ),
              ),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: s.t('OTP بھیجیں', 'Send OTP'),
                isLoading: _loading,
                onPressed: _requestOtp,
              ),
            ] else if (_step == 1) ...[
              Text(
                s.t('OTP تصدیق', 'Verify OTP'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(s.t(
                '${_identifierCtrl.text.trim()} کے لیے 6 ہندسوں کا کوڈ درج کریں۔',
                'Enter the 6-digit verification code for ${_identifierCtrl.text.trim()}.',
              )),
              if (_devOtpHint != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.goldenAccent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'OTP: $_devOtpHint',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: s.t('6 ہندسوں کا OTP', '6-Digit OTP'),
                  prefixIcon: const Icon(Icons.pin_outlined),
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: s.t('کوڈ تصدیق کریں', 'Verify Code'),
                isLoading: _loading,
                onPressed: _verifyOtp,
              ),
            ] else ...[
              Text(
                s.t('نیا پاس ورڈ سیٹ کریں', 'Set New Password'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(s.invalidPassword),
              const SizedBox(height: 20),
              TextField(
                controller: _newPassCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: s.passwordLabel,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: s.t('پاس ورڈ اپڈیٹ کریں', 'Update Password'),
                isLoading: _loading,
                onPressed: _resetPassword,
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}
