import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class ManagerStaffScreen extends ConsumerWidget {
  const ManagerStaffScreen({super.key});

  Future<void> _showCreateStaffDialog(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+923');
    final passCtrl = TextEditingController();
    final licenseCtrl = TextEditingController();
    String selectedRole = 'driver';

    await showDialog<void>(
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
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementStaffProvider.notifier).createStaff({
                    'fullName': nameCtrl.text,
                    'email': emailCtrl.text,
                    'phone': phoneCtrl.text,
                    'password': passCtrl.text,
                    'role': selectedRole,
                    'city': 'Mardan',
                    'licenseNumber': licenseCtrl.text,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(ref.read(dioClientProvider).parseError(e).message),
                        backgroundColor: AppColors.error,
                      ),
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final currentUserId = ref.watch(authProvider).user?.id;
    final staffAsync = ref.watch(managementStaffProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('عملہ مینجمنٹ (منیجر، منشی، ڈرائیور)', 'Staff Management')),
        actions: [
          IconButton(
            onPressed: () => ref.read(managementStaffProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'manager_staff_fab',
        onPressed: () => _showCreateStaffDialog(context, ref),
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: AppColors.goldenAccent,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.t('نیا عملہ', 'Add Staff')),
      ),
      body: staffAsync.when(
        loading: () => const ManagementLoadingView(maxWidth: 900, count: 4),
        error: (err, _) => ErrorStateView(
          message: ref.read(dioClientProvider).parseError(err).message,
          onRetry: () => ref.read(managementStaffProvider.notifier).refresh(),
        ),
        data: (staff) => RefreshIndicator(
          onRefresh: () => ref.read(managementStaffProvider.notifier).refresh(),
          child: ResponsiveCenter(
            maxWidth: 900,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: staff.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final u = staff[i];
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
                              onChanged: (_) async {
                                try {
                                  await ref.read(managementStaffProvider.notifier).toggleActive(u.id);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(ref.read(dioClientProvider).parseError(e).message),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
