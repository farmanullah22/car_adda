import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class MonshiQueueScreen extends ConsumerWidget {
  const MonshiQueueScreen({super.key});

  Future<void> _openRoznamchaModal(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final rozAsync = ref.read(roznamchaProvider);
    final defaultCash = rozAsync.valueOrNull?.liveSummary.netCashHandoverPkr ?? 0;
    final cashCtrl = TextEditingController(text: '${defaultCash < 0 ? 0 : defaultCash}');
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.submitRoznamcha),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (rozAsync.valueOrNull != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  '${s.t('آج کا حساب', 'Today Expected')}: ${formatPkrUrdu(defaultCash, s)}',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.royalBlue),
                ),
              ),
            TextField(
              controller: cashCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('کاؤنٹر میں نقد رقم (روپے)', 'Cash Counted (PKR)')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: InputDecoration(labelText: s.t('نوٹ / تفصیل', 'Notes')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(roznamchaProvider.notifier).submitClosing(
                      cashCountedPkr: int.tryParse(cashCtrl.text) ?? 0,
                      notes: notesCtrl.text,
                    );
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(s.t('روزنامچہ جمع ہو گیا', 'Daily closing submitted')),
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
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;
    final filter = ref.watch(scheduleFilterProvider);
    final schedulesAsync = ref.watch(managementSchedulesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.navQueue}',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            Text(
              '${s.roleLabel('monshi')}: ${user?.fullName ?? ''}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _openRoznamchaModal(context, ref),
            icon: const Icon(Icons.fact_check_outlined),
            tooltip: s.roznamcha,
          ),
          IconButton(
            onPressed: () => ref.read(languageProvider.notifier).toggle(),
            icon: const Icon(Icons.translate_rounded),
          ),
          IconButton(
            onPressed: () => ref.read(managementSchedulesProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          ResponsiveCenter(
            maxWidth: 960,
            child: ManagementFilterBar(
              filter: filter,
              s: s,
              onChanged: (next) => ref.read(scheduleFilterProvider.notifier).state = next,
              statusOptions: [
                ('all', s.allFilter),
                ('scheduled', s.scheduleStatus('scheduled')),
                ('boarding', s.scheduleStatus('boarding')),
                ('departed', s.scheduleStatus('departed')),
              ],
            ),
          ),
          Expanded(
            child: schedulesAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(managementSchedulesProvider.notifier).refresh(),
              ),
              data: (schedules) => schedules.isEmpty
                  ? EmptyStateView(
                      icon: Icons.directions_bus_outlined,
                      title: s.noData,
                      subtitle: s.t('ابھی کوئی گاڑی باری میں نہیں ہے', 'No schedules in departure queue yet'),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.read(managementSchedulesProvider.notifier).refresh(),
                      child: ResponsiveCenter(
                        maxWidth: 960,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: schedules.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final sch = schedules[i];
                            return AnimatedEntrance(
                              index: i,
                              child: AppInteractiveCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryNavy,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '${s.queueNo} ${sch.queueNumber}',
                                            style: const TextStyle(
                                              color: AppColors.goldenAccent,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            '${s.cityName(sch.route.originCity)} → ${s.cityName(sch.route.destinationCity)}',
                                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                                          ),
                                        ),
                                        StatusPill(
                                          label: s.scheduleStatus(sch.status),
                                          color: scheduleStatusColor(sch.status),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${sch.bus.name} (${sch.bus.registrationNumber}) • ${AppFormatters.dateTime(sch.departureTime)}',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${s.roleLabel('driver')}: ${sch.driverName.isEmpty ? s.t('مقرر نہیں', 'Unassigned') : sch.driverName} • '
                                      '${s.available}: ${sch.availableSeats}/${sch.totalSeats} • '
                                      '${s.t('اڈہ فیس', 'Commission')}: ${formatPkrUrdu(sch.addaCommissionPkr, s)}',
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: sch.status == 'cancelled' || sch.status == 'completed'
                                              ? null
                                              : () => Navigator.of(context).pushNamed(
                                                    AppRoutes.seatSelection,
                                                    arguments: sch,
                                                  ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.royalBlue,
                                            minimumSize: const Size(140, 40),
                                          ),
                                          icon: const Icon(Icons.event_seat_rounded, size: 17),
                                          label: Text(s.t('سیٹ بک کریں', 'Book Seat')),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => showPassengerManifestSheet(
                                            context: context,
                                            client: ref.read(dioClientProvider),
                                            schedule: sch,
                                            s: s,
                                          ),
                                          style: OutlinedButton.styleFrom(minimumSize: const Size(120, 40)),
                                          icon: const Icon(Icons.groups_rounded, size: 17),
                                          label: Text(s.viewManifest),
                                        ),
                                        if (sch.status == 'scheduled')
                                          ActionChip(
                                            label: Text(s.scheduleStatus('boarding')),
                                            onPressed: () => ref
                                                .read(managementSchedulesProvider.notifier)
                                                .updateStatus(sch.id, 'boarding'),
                                          ),
                                        if (sch.status == 'scheduled' || sch.status == 'boarding')
                                          ActionChip(
                                            label: Text(s.scheduleStatus('departed')),
                                            onPressed: () => ref
                                                .read(managementSchedulesProvider.notifier)
                                                .updateStatus(sch.id, 'departed'),
                                          ),
                                        if (sch.status == 'departed')
                                          ActionChip(
                                            label: Text(s.scheduleStatus('completed')),
                                            onPressed: () => ref
                                                .read(managementSchedulesProvider.notifier)
                                                .updateStatus(sch.id, 'completed'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
