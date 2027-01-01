import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class ManagerStaffScreen extends ConsumerWidget {
  const ManagerStaffScreen({super.key});

  Future<void> _showCreateStaffDialog(BuildContext context, WidgetRef ref, List<StandModel> stands) async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+923');
    final passCtrl = TextEditingController();
    final licenseCtrl = TextEditingController();
    final vehicleCtrl = TextEditingController();
    String selectedRole = 'driver';
    String standId = stands.isNotEmpty ? stands.first.id : '';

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
                if (stands.isNotEmpty && selectedRole != 'manager') ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: standId,
                    decoration: InputDecoration(labelText: s.selectStandLabel),
                    items: stands.map((st) => DropdownMenuItem(value: st.id, child: Text('${st.name} (${st.code})'))).toList(),
                    onChanged: (v) => setModalState(() => standId = v ?? standId),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.t('مکمل نام', 'Full Name'))),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, decoration: InputDecoration(labelText: s.t('ای میل', 'Email'))),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: s.t('فون نمبر', 'Phone'))),
                const SizedBox(height: 10),
                TextField(controller: passCtrl, obscureText: true, decoration: InputDecoration(labelText: s.passwordLabel)),
                if (selectedRole == 'driver') ...[
                  const SizedBox(height: 10),
                  TextField(controller: vehicleCtrl, decoration: InputDecoration(labelText: s.t('گاڑی نمبر پلیٹ', 'Vehicle Plate'))),
                  const SizedBox(height: 10),
                  TextField(controller: licenseCtrl, decoration: InputDecoration(labelText: s.t('ڈرائیونگ لائسنس نمبر', 'License Number'))),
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
                    if (standId.isNotEmpty && selectedRole != 'manager') 'standId': standId,
                    'city': 'Mardan',
                    'assignedVehicle': vehicleCtrl.text.trim(),
                    'licenseNumber': licenseCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(ref.read(dioClientProvider).parseError(e).message), backgroundColor: AppColors.error),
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

  Future<void> _showAssignStandDialog(BuildContext context, WidgetRef ref, AppUser u, List<StandModel> stands) async {
    final s = ref.read(stringsProvider);
    String standId = stands.any((st) => st.id == u.standId) ? u.standId : (stands.isNotEmpty ? stands.first.id : '');
    final vehCtrl = TextEditingController(text: u.assignedVehicle);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('${s.t('اسٹینڈ تفویض کریں', 'Assign Stand')}: ${u.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (stands.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: standId,
                  decoration: InputDecoration(labelText: s.selectStandLabel),
                  items: stands.map((st) => DropdownMenuItem(value: st.id, child: Text('${st.name} (${st.code})'))).toList(),
                  onChanged: (v) => setS(() => standId = v ?? standId),
                ),
              if (u.role == 'driver') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: vehCtrl,
                  decoration: InputDecoration(labelText: s.t('تفویض گاڑی', 'Assigned Vehicle Plate')),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                await ref.read(managementStaffProvider.notifier).assignStand(
                      u.id,
                      standId: standId.isNotEmpty ? standId : null,
                      assignedVehicle: vehCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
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
    final stands = ref.watch(standsProvider).valueOrNull ?? const <StandModel>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('عملہ و منظوریاں', 'Staff & Approvals')),
        actions: [
          IconButton(
            onPressed: () => ref.read(managementStaffProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'manager_staff_fab',
        onPressed: () => _showCreateStaffDialog(context, ref, stands),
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
                final isPending = u.approvalStatus == 'pending';
                final roleColor = u.role == 'manager'
                    ? AppColors.forestSecondary
                    : u.role == 'monshi'
                        ? AppColors.emeraldPrimary
                        : const Color(0xFF0F766E);
                return AnimatedEntrance(
                  index: i,
                  child: AppInteractiveCard(
                    borderColor: isPending ? AppColors.goldAccent : null,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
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
                          title: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(u.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                              StatusPill(label: s.roleLabel(u.role), color: roleColor),
                              if (isPending) StatusPill(label: s.pendingLabel, color: AppColors.warning),
                            ],
                          ),
                          subtitle: Text(
                            '${u.phone} • ${u.email}'
                            '${u.standName.isNotEmpty ? '\n${s.t('اسٹینڈ', 'Stand')}: ${u.standName}' : ''}'
                            '${u.assignedVehicle.isNotEmpty ? ' • ${u.assignedVehicle}' : ''}',
                          ),
                          trailing: u.id == currentUserId
                              ? StatusPill(label: s.t('فعال (آپ)', 'You'), color: AppColors.success)
                              : Switch(
                                  value: u.isActive,
                                  onChanged: (_) => ref.read(managementStaffProvider.notifier).toggleActive(u.id),
                                ),
                        ),
                        if (isPending) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => ref.read(managementStaffProvider.notifier).approveStaff(u.id, 'approved'),
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, minimumSize: const Size(110, 36)),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: Text(s.approve),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () => ref.read(managementStaffProvider.notifier).approveStaff(u.id, 'rejected'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(100, 36)),
                                icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                                label: Text(s.reject, style: const TextStyle(color: AppColors.error)),
                              ),
                            ],
                          ),
                        ] else if (u.role != 'manager' && stands.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          OutlinedButton.icon(
                            onPressed: () => _showAssignStandDialog(context, ref, u, stands),
                            style: OutlinedButton.styleFrom(minimumSize: const Size(130, 34)),
                            icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                            label: Text(s.t('اسٹینڈ تبدیل کریں', 'Change Stand / Vehicle'), style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ],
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
