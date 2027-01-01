import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '+923');
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _addaCodeCtrl = TextEditingController(text: 'MRD-001');

  // Driver / vehicle fields
  final _licenseCtrl = TextEditingController();
  final _vehNameCtrl = TextEditingController();
  final _vehRegCtrl = TextEditingController();
  final _vehModelCtrl = TextEditingController();
  final _vehCapCtrl = TextEditingController(text: '16');

  String _role = 'driver'; // manager | monshi | driver
  String _vehCategory = 'Hiace';
  bool _obscure = true;
  bool _loadingLookup = false;
  bool _submitting = false;

  String? _verifiedAddaName;
  String? _lookupError;
  List<StandModel> _stands = [];
  String? _selectedStandId;

  XFile? _avatarFile;
  XFile? _vehiclePhotoFile;

  @override
  void initState() {
    super.initState();
    _lookupAdda();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _addaCodeCtrl.dispose();
    _licenseCtrl.dispose();
    _vehNameCtrl.dispose();
    _vehRegCtrl.dispose();
    _vehModelCtrl.dispose();
    _vehCapCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupAdda() async {
    final code = _addaCodeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() {
      _loadingLookup = true;
      _lookupError = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.get('/auth/addas/$code/stands');
      final adda = res.data['data']['adda'] as Map<String, dynamic>;
      final list = (res.data['data']['stands'] as List<dynamic>? ?? [])
          .map((e) => StandModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _verifiedAddaName = '${adda['name']} (${adda['code']})';
        _stands = list;
        _selectedStandId = list.isNotEmpty ? list.first.id : null;
        _loadingLookup = false;
      });
    } catch (_) {
      // Offline preview lookup fallback for MRD-001 / PSH-002
      if (!mounted) return;
      if (code == 'MRD-001' || code == 'PSH-002') {
        final demoStands = client.demoPreview.standsForAddaCode(code);
        setState(() {
          _verifiedAddaName = code == 'MRD-001' ? 'Mardan General Adda (MRD-001)' : 'Peshawar Ring Road Adda (PSH-002)';
          _stands = demoStands.map(StandModel.fromJson).toList();
          _selectedStandId = _stands.isNotEmpty ? _stands.first.id : null;
          _loadingLookup = false;
        });
        return;
      }
      setState(() {
        _verifiedAddaName = null;
        _stands = [];
        _selectedStandId = null;
        _lookupError = ref.read(stringsProvider).t('اڈہ کوڈ درست نہیں ملا', 'Adda Code not found');
        _loadingLookup = false;
      });
    }
  }

  Future<void> _pickImage(bool isVehicle) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
    if (picked != null && mounted) {
      setState(() {
        if (isVehicle) {
          _vehiclePhotoFile = picked;
        } else {
          _avatarFile = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final s = ref.read(stringsProvider);
    if (!_formKey.currentState!.validate()) return;
    if (_verifiedAddaName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('پہلے درست اڈہ کوڈ کی تصدیق کریں', 'Verify Adda Code first')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if ((_role == 'monshi' || _role == 'driver') && (_selectedStandId == null || _selectedStandId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('بس اسٹینڈ منتخب کریں', 'Please select a Bus Stand')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    final client = ref.read(dioClientProvider);
    try {
      final map = <String, dynamic>{
        'fullName': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'password': _passwordCtrl.text,
        'role': _role,
        'addaCode': _addaCodeCtrl.text.trim().toUpperCase(),
        if (_selectedStandId != null) 'standId': _selectedStandId,
        if (_role == 'driver') ...{
          'licenseNumber': _licenseCtrl.text.trim(),
          'vehicleName': _vehNameCtrl.text.trim(),
          'vehicleRegistrationNumber': _vehRegCtrl.text.trim().toUpperCase(),
          'vehicleCategory': _vehCategory,
          'vehicleModel': _vehModelCtrl.text.trim(),
          'vehicleCapacity': int.tryParse(_vehCapCtrl.text.trim()) ?? 16,
        },
      };

      dynamic bodyData = map;
      if (!kIsWeb && (_avatarFile != null || _vehiclePhotoFile != null)) {
        final fd = FormData.fromMap(map);
        if (_avatarFile != null) {
          fd.files.add(MapEntry('avatar', await MultipartFile.fromFile(_avatarFile!.path)));
        }
        if (_vehiclePhotoFile != null) {
          fd.files.add(MapEntry('vehiclePhoto', await MultipartFile.fromFile(_vehiclePhotoFile!.path)));
        }
        bodyData = fd;
      }

      try {
        await client.dio.post(
          '/auth/register-staff',
          data: bodyData,
          options: Options(
            sendTimeout: const Duration(milliseconds: 1200),
            receiveTimeout: const Duration(milliseconds: 1200),
            extra: const {'demoTimeout': true},
          ),
        );
      } catch (e) {
        final parsed = client.parseError(e);
        if (parsed.code == 'NETWORK_UNREACHABLE') {
          client.demoPreview.handle(RequestOptions(path: '/auth/register-staff', method: 'POST', data: map));
          await client.storage.saveDemoStateJson(client.demoPreview.exportStateJson());
        } else {
          rethrow;
        }
      }
      if (!mounted) return;
      setState(() => _submitting = false);

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.t('درخواست جمع ہو گئی', 'Registration Submitted')),
          content: Text(
            s.t(
              'آپ کی $_verifiedAddaName درخواست جمع کر دی گئی ہے۔ منیجر یا سپر ایڈمن کی منظوری کے بعد آپ لاگ اِن کر سکیں گے۔',
              'Your request to join $_verifiedAddaName is pending approval by your Manager or Super Admin. Once approved, you can sign in.',
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.t('ٹھیک ہے', 'OK')),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      final parsed = client.parseError(e);
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(parsed.message), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.navRegister)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('1. کردار اور اڈہ کی تصدیق', '1. Role & Adda Verification'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<String>(
                          segments: [
                            ButtonSegment(value: 'driver', label: Text(s.roleLabel('driver')), icon: const Icon(Icons.directions_bus_rounded)),
                            ButtonSegment(value: 'monshi', label: Text(s.roleLabel('monshi')), icon: const Icon(Icons.receipt_long_rounded)),
                            ButtonSegment(value: 'manager', label: Text(s.roleLabel('manager')), icon: const Icon(Icons.admin_panel_settings_rounded)),
                          ],
                          selected: {_role},
                          onSelectionChanged: (sel) => setState(() => _role = sel.first),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _addaCodeCtrl,
                                textCapitalization: TextCapitalization.characters,
                                decoration: InputDecoration(
                                  labelText: s.addaCodeLabel,
                                  hintText: 'MRD-001',
                                  prefixIcon: const Icon(Icons.qr_code_rounded),
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty) ? s.t('اڈہ کوڈ ضروری ہے', 'Required') : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 50,
                              child: OutlinedButton.icon(
                                onPressed: _loadingLookup ? null : _lookupAdda,
                                icon: _loadingLookup
                                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(Icons.verified_rounded, size: 18),
                                label: Text(s.verifyAddaBtn),
                              ),
                            ),
                          ],
                        ),
                        if (_verifiedAddaName != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _verifiedAddaName!,
                                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.success),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_lookupError != null) ...[
                          const SizedBox(height: 8),
                          Text(_lookupError!, style: const TextStyle(color: AppColors.error, fontSize: 12.5)),
                        ],
                        if ((_role == 'monshi' || _role == 'driver') && _stands.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedStandId,
                            decoration: InputDecoration(
                              labelText: s.selectStandLabel,
                              prefixIcon: const Icon(Icons.location_on_outlined),
                            ),
                            items: _stands
                                .map((st) => DropdownMenuItem(
                                      value: st.id,
                                      child: Text('${st.name} (${st.code})'),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedStandId = v),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('2. ذاتی معلومات', '2. Personal Account Details'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(labelText: '${s.fullName} *', prefixIcon: const Icon(Icons.person_outline_rounded)),
                          validator: (v) => (v == null || v.trim().length < 2) ? s.t('مکمل نام درج کریں', 'Enter full name') : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(labelText: '${s.t('فون نمبر', 'Phone')} *', prefixIcon: const Icon(Icons.phone_outlined)),
                                validator: (v) => (v == null || v.trim().length < 7) ? s.t('درست فون نمبر', 'Valid phone required') : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(labelText: '${s.t('ای میل', 'Email')} *', prefixIcon: const Icon(Icons.email_outlined)),
                                validator: (v) => (v == null || !v.contains('@')) ? s.t('درست ای میل', 'Valid email required') : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: '${s.passwordLabel} *',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                validator: (v) => (v == null || v.length < 6) ? s.invalidPassword : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _confirmCtrl,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: s.t('پاس ورڈ تصدیق *', 'Confirm Password *'),
                                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                                ),
                                validator: (v) => v != _passwordCtrl.text ? s.t('پاس ورڈ مختلف ہیں', 'Passwords do not match') : null,
                              ),
                            ),
                          ],
                        ),
                        if (_role == 'manager') ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _pickImage(false),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: Text(
                              _avatarFile != null
                                  ? '${s.t('منتخب تصویر:', 'Selected:')} ${_avatarFile!.name}'
                                  : s.t('پروفائل تصویر (اختیاری)', 'Profile Photo (Optional)'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_role == 'driver') ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('3. گاڑی اور لائسنس کی تفصیل', '3. Vehicle & License Information'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _vehNameCtrl,
                            decoration: InputDecoration(
                              labelText: s.t('گاڑی کا نام *', 'Vehicle Name *'),
                              hintText: 'e.g. Mardan Express Hiace',
                              prefixIcon: const Icon(Icons.directions_bus_rounded),
                            ),
                            validator: (v) => _role == 'driver' && (v == null || v.trim().isEmpty)
                                ? s.t('گاڑی کا نام ضروری ہے', 'Vehicle name required')
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _vehRegCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  decoration: InputDecoration(
                                    labelText: s.t('نمبر پلیٹ *', 'Registration # *'),
                                    hintText: 'MRD-2026',
                                  ),
                                  validator: (v) => _role == 'driver' && (v == null || v.trim().length < 3)
                                      ? s.t('نمبر پلیٹ ضروری ہے', 'Plate required')
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _vehCategory,
                                  isExpanded: true,
                                  decoration: InputDecoration(labelText: s.t('گاڑی کی قسم', 'Category')),
                                  items: const ['Hiace', 'Standard', 'Executive', 'Luxury', 'Sleeper', 'Van', 'Coaster']
                                      .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                                      .toList(),
                                  onChanged: (v) => setState(() => _vehCategory = v ?? 'Hiace'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _vehModelCtrl,
                                  decoration: InputDecoration(labelText: s.t('ماڈل / سال', 'Model / Year'), hintText: 'Toyota 2025'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _vehCapCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(labelText: s.t('سیٹیں (کیپیسٹی)', 'Capacity')),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _licenseCtrl,
                            decoration: InputDecoration(
                              labelText: s.t('ڈرائیونگ لائسنس نمبر', 'Driving License #'),
                              prefixIcon: const Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _pickImage(true),
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              _vehiclePhotoFile != null
                                  ? '${s.t('منتخب تصویر:', 'Selected:')} ${_vehiclePhotoFile!.name}'
                                  : s.t('گاڑی کی تصویر (اختیاری)', 'Vehicle Photo (Optional)'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                AppPrimaryButton(
                  label: s.t('رجسٹریشن جمع کرائیں', 'Submit Registration Request'),
                  icon: Icons.how_to_reg_rounded,
                  isLoading: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
