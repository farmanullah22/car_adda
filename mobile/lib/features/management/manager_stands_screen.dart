import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class ManagerStandsView extends ConsumerWidget {
  const ManagerStandsView({super.key});

  Future<void> _showStandDialog(BuildContext context, WidgetRef ref, {StandModel? existing}) async {
    final s = ref.read(stringsProvider);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing != null ? s.t('اسٹینڈ اپڈیٹ کریں', 'Edit Bus Stand') : s.t('نیا بس اسٹینڈ بنائیں', 'Add Bus Stand')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: '${s.t('اسٹینڈ کا نام', 'Stand Name')} *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? s.t('نام ضروری ہے', 'Required') : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: codeCtrl,
                  enabled: existing == null,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(labelText: s.t('اسٹینڈ کوڈ (خودکار اگر خالی)', 'Stand Code (auto if empty)')),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: locCtrl,
                  decoration: InputDecoration(labelText: s.t('مقام / گیٹ نمبر', 'Location / Bay')),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: s.t('تفصیل', 'Description')),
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
              final payload = {
                'name': nameCtrl.text.trim(),
                if (existing == null && codeCtrl.text.trim().isNotEmpty) 'code': codeCtrl.text.trim().toUpperCase(),
                'location': locCtrl.text.trim(),
                'description': descCtrl.text.trim(),
              };
              try {
                if (existing != null) {
                  await ref.read(standsProvider.notifier).updateStand(existing.id, payload);
                } else {
                  await ref.read(standsProvider.notifier).createStand(payload);
                }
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
    );
  }

  Future<void> _showStandDetailSheet(BuildContext context, WidgetRef ref, StandModel st) async {
    final s = ref.read(stringsProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final async = ref.watch(standDetailsProvider(st.id));
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(ref.read(dioClientProvider).parseError(e).message)),
              data: (data) {
                final fin = data['financials'] as Map<String, dynamic>? ?? {};
                final monshis = data['monshis'] as List<dynamic>? ?? [];
                final drivers = data['drivers'] as List<dynamic>? ?? [];
                final vehicles = data['vehicles'] as List<dynamic>? ?? [];
                return ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text('${st.name} (${st.code})', style: Theme.of(ctx).textTheme.headlineSmall),
                    Text(st.location, style: Theme.of(ctx).textTheme.bodySmall),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ManagementKpiCard(
                            title: s.t('آمدنی', 'Revenue'),
                            value: formatPkrUrdu((fin['revenuePkr'] as num?)?.toInt() ?? 0, s),
                            icon: Icons.payments_rounded,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ManagementKpiCard(
                            title: s.t('خالص بچت', 'Net Profit'),
                            value: formatPkrUrdu((fin['netProfitPkr'] as num?)?.toInt() ?? 0, s),
                            icon: Icons.account_balance_wallet_rounded,
                            color: AppColors.emeraldPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('${s.roleLabel('monshi')} (${monshis.length}) & ${s.roleLabel('driver')} (${drivers.length})',
                        style: Theme.of(ctx).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    ...[...monshis, ...drivers].map((u) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(u['fullName']?.toString() ?? ''),
                          subtitle: Text('${u['phone'] ?? ''} • ${u['assignedVehicle'] ?? ''}'),
                          trailing: StatusPill(label: s.roleLabel(u['role']?.toString() ?? ''), color: AppColors.emeraldPrimary),
                        )),
                    const Divider(),
                    Text('${s.navVehicles} (${vehicles.length})', style: Theme.of(ctx).textTheme.titleMedium),
                    ...vehicles.map((v) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(v['name']?.toString() ?? ''),
                          subtitle: Text(v['registrationNumber']?.toString() ?? ''),
                        )),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final standsAsync = ref.watch(standsProvider);

    return standsAsync.when(
      loading: () => const ManagementLoadingView(maxWidth: 960, count: 3),
      error: (err, _) => ErrorStateView(
        message: ref.read(dioClientProvider).parseError(err).message,
        onRetry: () => ref.read(standsProvider.notifier).refresh(),
      ),
      data: (stands) => RefreshIndicator(
        onRefresh: () => ref.read(standsProvider.notifier).refresh(),
        child: ResponsiveCenter(
          maxWidth: 960,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${s.navStands} (${stands.length})', style: Theme.of(context).textTheme.titleMedium),
                  ElevatedButton.icon(
                    onPressed: () => _showStandDialog(context, ref),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(120, 40)),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.t('نیا اسٹینڈ', 'Add Stand')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (stands.isEmpty)
                EmptyStateView(icon: Icons.storefront_outlined, title: s.noData, subtitle: s.t('پہلا بس اسٹینڈ شامل کریں', 'Add your first Bus Stand'))
              else
                ...stands.map((st) {
                  final active = st.status == 'active';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppInteractiveCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => _showStandDetailSheet(context, ref, st),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text('${st.name} (${st.code})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                              ),
                              StatusPill(
                                label: active ? s.t('فعال', 'Active') : s.t('بند', 'Inactive'),
                                color: active ? AppColors.success : AppColors.error,
                              ),
                            ],
                          ),
                          if (st.location.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(st.location, style: Theme.of(context).textTheme.bodySmall),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${st.monshisCount} ${s.roleLabel('monshi')} • ${st.driversCount} ${s.roleLabel('driver')} • ${st.vehiclesCount} ${s.navVehicles}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                formatPkrUrdu(st.revenuePkr, s),
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.emeraldPrimary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _showStandDialog(context, ref, existing: st),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(86, 34)),
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: Text(s.t('ترمیم', 'Edit'), style: const TextStyle(fontSize: 12)),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () => ref.read(standsProvider.notifier).toggleStand(st.id),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(96, 34)),
                                icon: const Icon(Icons.power_settings_new_rounded, size: 15),
                                label: Text(active ? s.t('بند کریں', 'Deactivate') : s.t('فعال کریں', 'Activate'), style: const TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
