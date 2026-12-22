import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late String _city;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameCtrl = TextEditingController(text: user?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
    _city = ApiConstants.pakistanCities.contains(user?.city) ? user!.city : 'Peshawar';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.put('/users/profile', data: {
        'fullName': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'city': _city,
      });
      await ref.read(authProvider.notifier).refreshProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated'), backgroundColor: AppColors.success),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('پروفائل میں ترمیم', 'Edit Profile'))),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ResponsiveCenter(
            maxWidth: 560,
            child: Column(
              children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: s.fullName),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? s.t('نام درج کریں', 'Enter your name')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneCtrl,
              decoration: InputDecoration(labelText: s.t('فون نمبر', 'Phone Number')),
              validator: (v) => (v == null || v.trim().length < 7)
                  ? s.t('درست فون نمبر درج کریں', 'Enter valid phone')
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _city,
              decoration: InputDecoration(labelText: s.t('شہر', 'Home City')),
              items: ApiConstants.pakistanCities
                  .map((c) => DropdownMenuItem(value: c, child: Text(s.cityName(c))))
                  .toList(),
              onChanged: (v) => setState(() => _city = v ?? 'Mardan'),
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: s.save,
              isLoading: _saving,
              onPressed: _save,
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
