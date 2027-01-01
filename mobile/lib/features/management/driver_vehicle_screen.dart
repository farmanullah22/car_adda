import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class DriverVehicleScreen extends ConsumerWidget {
  const DriverVehicleScreen({super.key});

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref, BusModel v) async {
    final s = ref.read(stringsProvider);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: v.name);
    final modelCtrl = TextEditingController(text: v.vehicleModel);
    final seatsCtrl = TextEditingController(text: '${v.totalSeats}');
    final descCtrl = TextEditingController(text: v.description);
    String category = v.busType;
    XFile? photoFile;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('گاڑی کی تفصیلات اپڈیٹ کریں', 'Update Vehicle Details')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: s.t('گاڑی کا نام', 'Vehicle Name')),
                    validator: (val) => (val == null || val.trim().isEmpty) ? s.t('نام ضروری ہے', 'Required') : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: const ['Hiace', 'Standard', 'Executive', 'Luxury', 'Sleeper', 'Van', 'Coaster'].contains(category)
                        ? category
                        : 'Standard',
                    decoration: InputDecoration(labelText: s.t('قسم', 'Category')),
                    items: const ['Hiace', 'Standard', 'Executive', 'Luxury', 'Sleeper', 'Van', 'Coaster']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) => setS(() => category = val ?? category),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: modelCtrl,
                    decoration: InputDecoration(labelText: s.t('ماڈل', 'Model')),
                  ),
                  if (v.approvalStatus == 'pending') ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: seatsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.t('سیٹیں', 'Capacity')),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: s.t('تفصیل', 'Description')),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200);
                      if (picked != null) setS(() => photoFile = picked);
                    },
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(photoFile != null ? photoFile!.name : s.uploadPhotoLabel),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await ref.read(driverVehicleProvider.notifier).updateVehicle(
                        {
                          'name': nameCtrl.text.trim(),
                          'vehicleModel': modelCtrl.text.trim(),
                          'busType': category,
                          'description': descCtrl.text.trim(),
                          if (v.approvalStatus == 'pending') 'totalSeats': int.tryParse(seatsCtrl.text) ?? v.totalSeats,
                        },
                        photo: photoFile,
                      );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.t('گاڑی کی معلومات محفوظ ہو گئیں', 'Vehicle details updated')),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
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
    final user = ref.watch(authProvider).user;
    final apiBase = ref.watch(apiBaseUrlProvider);
    final vehicleAsync = ref.watch(driverVehicleProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.myVehicleTitle),
        actions: [
          IconButton(
            onPressed: () => ref.read(driverVehicleProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: vehicleAsync.when(
        loading: () => const ManagementLoadingView(maxWidth: 820, count: 2),
        error: (err, _) => ErrorStateView(
          message: ref.read(dioClientProvider).parseError(err).message,
          onRetry: () => ref.read(driverVehicleProvider.notifier).refresh(),
        ),
        data: (v) => v == null
            ? EmptyStateView(
                icon: Icons.directions_bus_outlined,
                title: s.noData,
                subtitle: s.t('ابھی آپ کے اکاؤنٹ کے ساتھ کوئی گاڑی منسلک نہیں ہے', 'No vehicle linked to your driver account yet'),
              )
            : RefreshIndicator(
                onRefresh: () => ref.read(driverVehicleProvider.notifier).refresh(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: ResponsiveCenter(
                    maxWidth: 820,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppVehicleImage(
                                imageRef: v.primaryImage,
                                apiBaseUrl: apiBase,
                                width: double.infinity,
                                height: 190,
                                borderRadius: BorderRadius.zero,
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            v.name,
                                            style: Theme.of(context).textTheme.headlineSmall,
                                          ),
                                        ),
                                        StatusPill(
                                          label: v.approvalStatus == 'approved'
                                              ? s.approvedLabel
                                              : v.approvalStatus == 'rejected'
                                                  ? s.rejectedLabel
                                                  : s.pendingLabel,
                                          color: v.approvalStatus == 'approved'
                                              ? AppColors.success
                                              : v.approvalStatus == 'rejected'
                                                  ? AppColors.error
                                                  : AppColors.warning,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${v.registrationNumber} • ${v.busType}${v.vehicleModel.isNotEmpty ? ' • ${v.vehicleModel}' : ''}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.emeraldPrimary),
                                    ),
                                    const Divider(height: 22),
                                    _InfoRow(label: s.t('کل سیٹیں', 'Capacity'), value: '${v.totalSeats} ${s.seats}'),
                                    _InfoRow(
                                      label: s.t('متعلقہ بس اسٹینڈ', 'Assigned Stand'),
                                      value: v.standName.isNotEmpty ? v.standName : (user?.standName.isNotEmpty == true ? user!.standName : 'Mardan Adda'),
                                    ),
                                    _InfoRow(label: s.t('ڈرائیور لائسنس', 'License #'), value: user?.licenseNumber.isNotEmpty == true ? user!.licenseNumber : '—'),
                                    if (v.description.isNotEmpty) _InfoRow(label: s.t('تفصیل', 'Notes'), value: v.description),
                                    const SizedBox(height: 16),
                                    AppPrimaryButton(
                                      label: s.t('گاڑی کی تفصیلات / تصویر اپڈیٹ کریں', 'Edit Vehicle & Photo'),
                                      icon: Icons.edit_rounded,
                                      onPressed: () => _showEditDialog(context, ref, v),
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
              ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Flexible(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600), textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
