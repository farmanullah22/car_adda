import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_widgets.dart';

class ManagerStaffScreen extends ConsumerStatefulWidget {
  const ManagerStaffScreen({super.key});

  @override
  ConsumerState<ManagerStaffScreen> createState() => _ManagerStaffScreenState();
}

class _ManagerStaffScreenState extends ConsumerState<ManagerStaffScreen> {
  bool _loading = true;
  String? _error;
  List<AppUser> _staff = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.get('/management/staff');
      final list = res.data['data']['staff'] as List<dynamic>? ?? [];
      if (!mounted) return;
      setState(() {
        _staff = list.map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = client.parseError(e).message;
        _loading = false;
      });
    }
  }

  Future<void> _toggleActive(AppUser user) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.patch('/management/staff/${user.id}/toggle');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _showCreateStaffDialog() async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+923');
    final passCtrl = TextEditingController();
    final licenseCtrl = TextEditingController();
    String selectedRole = 'driver';

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(s.t('نیا عملہ شامل کریں', 'Add Staff Account')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(labelText: s.t('عہدہ / کردار', 'Role')),
                  items: [
                    DropdownMenuItem(value: 'driver', child: Text(s.roleLabel('driver'))),
                    DropdownMenuItem(value: 'monshi', child: Text(s.roleLabel('monshi'))),
                    DropdownMenuItem(value: 'manager', child: Text(s.roleLabel('manager'))),
                  ],
                  onChanged: (v) => setModalState(() => selectedRole = v ?? 'driver'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: s.t('مکمل نام', 'Full Name')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(labelText: s.t('ای میل', 'Email')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: InputDecoration(labelText: s.t('فون نمبر', 'Phone')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: s.passwordLabel),
                ),
                if (selectedRole == 'driver') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: licenseCtrl,
                    decoration: InputDecoration(labelText: s.t('ڈرائیونگ لائسنس نمبر', 'License Number')),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                final client = ref.read(dioClientProvider);
                try {
                  await client.dio.post('/management/staff', data: {
                    'fullName': nameCtrl.text,
                    'email': emailCtrl.text,
                    'phone': phoneCtrl.text,
                    'password': passCtrl.text,
                    'role': selectedRole,
                    'city': 'Mardan',
                    'licenseNumber': licenseCtrl.text,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
                    );
                  }
                }
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final currentUserId = ref.watch(authProvider).user?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('عملہ مینجمنٹ (منیجر، منشی، ڈرائیور)', 'Staff Management')),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'manager_staff_fab',
        onPressed: _showCreateStaffDialog,
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: AppColors.goldenAccent,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.t('نیا عملہ', 'Add Staff')),
      ),
      body: _loading
          ? const ManagementLoadingView(maxWidth: 900, count: 4)
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ResponsiveCenter(
                    maxWidth: 900,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      itemCount: _staff.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final u = _staff[i];
                        final roleColor = u.role == 'manager'
                            ? AppColors.primaryNavy
                            : u.role == 'monshi'
                                ? AppColors.royalBlue
                                : const Color(0xFF0F766E);
                        return AnimatedEntrance(
                          index: i,
                          child: AppInteractiveCard(
                            child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: roleColor.withValues(alpha: 0.14),
                              child: Icon(
                                u.role == 'manager'
                                    ? Icons.admin_panel_settings_rounded
                                    : u.role == 'monshi'
                                        ? Icons.receipt_long_rounded
                                        : Icons.directions_bus_rounded,
                                color: roleColor,
                              ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(u.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                                ),
                                const SizedBox(width: 8),
                                StatusPill(label: s.roleLabel(u.role), color: roleColor),
                              ],
                            ),
                            subtitle: Text(
                              '${u.phone} • ${u.email}'
                              '${u.licenseNumber.isNotEmpty ? '\n${s.t('لائسنس', 'License')}: ${u.licenseNumber}' : ''}',
                            ),
                            isThreeLine: u.licenseNumber.isNotEmpty,
                            trailing: u.id == currentUserId
                                ? StatusPill(label: s.t('فعال (آپ)', 'Active (You)'), color: AppColors.success)
                                : Switch(
                                    value: u.isActive,
                                    onChanged: (_) => _toggleActive(u),
                                  ),
                          ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
    );
  }
}
