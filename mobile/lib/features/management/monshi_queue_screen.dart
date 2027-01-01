import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class MonshiQueueScreen extends ConsumerWidget {
  const MonshiQueueScreen({super.key});

  Future<void> _openAssignNumberModal(
    BuildContext context,
    WidgetRef ref,
    ManagementFleetData fleet,
    int suggestedQueue,
  ) async {
    final s = ref.read(stringsProvider);
    if (fleet.buses.isEmpty || fleet.routes.isEmpty) return;

    String routeId = fleet.routes.first.id;
    String busId = fleet.buses.first.id;
    String driverId = fleet.drivers.isNotEmpty ? fleet.drivers.first.id : '';
    final queueCtrl = TextEditingController(text: '$suggestedQueue');
    final fareCtrl = TextEditingController(text: '950');
    final commCtrl = TextEditingController(text: '300');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.assignQueueTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: queueCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.queueNo,
                    prefixIcon: const Icon(Icons.format_list_numbered_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                if (fleet.drivers.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: driverId,
                    decoration: InputDecoration(labelText: s.roleLabel('driver')),
                    items: fleet.drivers.map((d) => DropdownMenuItem(value: d.id, child: Text(d.fullName))).toList(),
                    onChanged: (v) => setS(() => driverId = v ?? driverId),
                  ),
                  const SizedBox(height: 10),
                ],
                DropdownButtonFormField<String>(
                  initialValue: busId,
                  decoration: InputDecoration(labelText: s.t('گاڑی / کوچ', 'Vehicle / Coach')),
                  items: fleet.buses
                      .map((b) => DropdownMenuItem(value: b.id, child: Text('${b.name} (${b.registrationNumber})')))
                      .toList(),
                  onChanged: (v) => setS(() => busId = v ?? busId),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: routeId,
                  decoration: InputDecoration(labelText: s.t('روٹ', 'Route')),
                  items: fleet.routes
                      .map((r) => DropdownMenuItem(
                            value: r.id,
                            child: Text('${s.cityName(r.originCity)} → ${s.cityName(r.destinationCity)}'),
                          ))
                      .toList(),
                  onChanged: (v) => setS(() => routeId = v ?? routeId),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fareCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.t('کرایہ (روپے)', 'Fare')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: commCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.t('اڈہ کمیشن', 'Commission')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementSchedulesProvider.notifier).createSchedule({
                    'busId': busId,
                    'routeId': routeId,
                    'driverId': driverId.isEmpty ? null : driverId,
                    'queueNumber': int.tryParse(queueCtrl.text) ?? suggestedQueue,
                    'basePricePkr': int.tryParse(fareCtrl.text) ?? 950,
                    'addaCommissionPkr': int.tryParse(commCtrl.text) ?? 300,
                  });
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.t('نیا باری نمبر شامل ہو گیا', 'Queue number assigned')), backgroundColor: AppColors.success),
                    );
                  }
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

  Future<void> _openEditQueueModal(
    BuildContext context,
    WidgetRef ref,
    BusScheduleModel sch,
    List<AppUser> drivers,
  ) async {
    final s = ref.read(stringsProvider);
    final queueCtrl = TextEditingController(text: '${sch.queueNumber}');
    String selectedDriverId = drivers.any((d) => d.id == sch.driverId)
        ? sch.driverId
        : (drivers.isNotEmpty ? drivers.first.id : '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.editQueueTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: queueCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.queueNo),
              ),
              if (drivers.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedDriverId,
                  decoration: InputDecoration(labelText: s.roleLabel('driver')),
                  items: drivers.map((d) => DropdownMenuItem(value: d.id, child: Text(d.fullName))).toList(),
                  onChanged: (v) => setS(() => selectedDriverId = v ?? selectedDriverId),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementSchedulesProvider.notifier).updateQueueAssignment(
                        sch.id,
                        queueNumber: int.tryParse(queueCtrl.text) ?? sch.queueNumber,
                        driverId: selectedDriverId.isEmpty ? null : selectedDriverId,
                      );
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
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.emeraldPrimary),
                ),
              ),
            TextField(
              controller: cashCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('کاؤنٹر میں نقد رقم (روپے)', 'Cash Counted (PKR)')),
            ),
            const SizedBox(height: 10),
            TextField(controller: notesCtrl, decoration: InputDecoration(labelText: s.t('نوٹ / تفصیل', 'Notes'))),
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
                    SnackBar(content: Text(s.t('روزنامچہ جمع ہو گیا', 'Daily closing submitted')), backgroundColor: AppColors.success),
                  );
                }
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;
    final filter = ref.watch(scheduleFilterProvider);
    final vehicleFilter = ref.watch(vehicleFilterProvider);
    final schedulesAsync = ref.watch(managementSchedulesProvider);
    final vehiclesAsync = ref.watch(vehiclesProvider);
    final monshiDash = ref.watch(monshiDashboardProvider).valueOrNull;
    final fleet = ref.watch(managementFleetProvider).valueOrNull;

    final maxQueue = (schedulesAsync.valueOrNull ?? [])
        .where((sc) => sc.status == 'scheduled' || sc.status == 'boarding' || sc.status == 'departed')
        .fold<int>(0, (mx, sc) => sc.queueNumber > mx ? sc.queueNumber : mx);
    final nextQueueNum = maxQueue + 1;

    final dashSummary = monshiDash?['summary'] as Map<String, dynamic>? ?? {};
    final standInfo = monshiDash?['stand'] as Map<String, dynamic>?;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s.appName} — ${s.navQueue}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
              Text(
                '${user?.fullName ?? ''}${standInfo != null ? ' • ${standInfo['name']}' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            IconButton(onPressed: () => _openRoznamchaModal(context, ref), icon: const Icon(Icons.fact_check_outlined), tooltip: s.roznamcha),
            IconButton(onPressed: () => ref.read(languageProvider.notifier).toggle(), icon: const Icon(Icons.translate_rounded)),
            IconButton(
              onPressed: () {
                ref.read(managementSchedulesProvider.notifier).refresh();
                ref.read(vehiclesProvider.notifier).refresh();
                ref.invalidate(monshiDashboardProvider);
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: s.t('باری و روانگی', 'Bari Queue')),
              Tab(text: s.t('رجسٹرڈ گاڑیاں', 'Vehicles')),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'monshi_assign_queue_fab',
          onPressed: fleet == null ? null : () => _openAssignNumberModal(context, ref, fleet, nextQueueNum),
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: AppColors.goldenAccent,
          icon: const Icon(Icons.add_circle_outline_rounded),
          label: Text(s.assignQueueTitle),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Monshi Dashboard Strip + Queue Board
            Column(
              children: [
                if (dashSummary.isNotEmpty)
                  ResponsiveCenter(
                    maxWidth: 960,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _StatChip(label: s.t('گاڑیاں', 'Vehicles'), val: '${dashSummary['totalRegisteredVehicles'] ?? 0}', color: AppColors.emeraldPrimary),
                            const SizedBox(width: 8),
                            _StatChip(label: s.t('انتظار', 'Waiting'), val: '${dashSummary['waitingVehicles'] ?? 0}', color: AppColors.forestSecondary),
                            const SizedBox(width: 8),
                            _StatChip(label: s.t('تیار', 'Ready'), val: '${dashSummary['readyVehicles'] ?? 0}', color: AppColors.warning),
                            const SizedBox(width: 8),
                            _StatChip(label: s.t('روانہ', 'Dispatched'), val: '${dashSummary['dispatchedVehicles'] ?? 0}', color: AppColors.info),
                            const SizedBox(width: 8),
                            _StatChip(label: s.t('مکمل', 'Done'), val: '${dashSummary['completedTrips'] ?? 0}', color: AppColors.success),
                          ],
                        ),
                      ),
                    ),
                  ),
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
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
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
                                              InkWell(
                                                onTap: fleet == null ? null : () => _openEditQueueModal(context, ref, sch, fleet.drivers),
                                                borderRadius: BorderRadius.circular(10),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                  decoration: BoxDecoration(color: AppColors.primaryNavy, borderRadius: BorderRadius.circular(10)),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text('${s.queueNo} ${sch.queueNumber}',
                                                          style: const TextStyle(color: AppColors.goldenAccent, fontWeight: FontWeight.w700, fontSize: 12)),
                                                      const SizedBox(width: 4),
                                                      const Icon(Icons.edit_rounded, size: 13, color: AppColors.goldenAccent),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  '${s.cityName(sch.route.originCity)} → ${s.cityName(sch.route.destinationCity)}',
                                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                                                ),
                                              ),
                                              StatusPill(label: s.scheduleStatus(sch.status), color: scheduleStatusColor(sch.status)),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text('${sch.bus.name} (${sch.bus.registrationNumber}) • ${AppFormatters.dateTime(sch.departureTime)}',
                                              style: const TextStyle(fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${s.roleLabel('driver')}: ${sch.driverName.isEmpty ? s.t('مقرر نہیں', 'Unassigned') : sch.driverName} • '
                                            '${s.available}: ${sch.availableSeats}/${sch.totalSeats} • '
                                            '${s.t('اڈہ فیس', 'Commission')}: ${formatPkrUrdu(sch.addaCommissionPkr, s)}',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              ElevatedButton.icon(
                                                onPressed: sch.status == 'cancelled' || sch.status == 'completed'
                                                    ? null
                                                    : () => Navigator.of(context).pushNamed(AppRoutes.seatSelection, arguments: sch),
                                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldPrimary, minimumSize: const Size(132, 38)),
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
                                                style: OutlinedButton.styleFrom(minimumSize: const Size(116, 38)),
                                                icon: const Icon(Icons.groups_rounded, size: 17),
                                                label: Text(s.viewManifest),
                                              ),
                                              if (sch.status == 'scheduled')
                                                ActionChip(
                                                  label: Text(s.t('تیار کریں', 'Mark Ready')),
                                                  onPressed: () => ref.read(managementSchedulesProvider.notifier).updateStatus(sch.id, 'boarding'),
                                                ),
                                              if (sch.status == 'scheduled' || sch.status == 'boarding')
                                                ActionChip(
                                                  label: Text(s.t('روانہ کریں', 'Dispatch')),
                                                  onPressed: () => ref.read(managementSchedulesProvider.notifier).updateStatus(sch.id, 'departed'),
                                                ),
                                              if (sch.status == 'departed')
                                                ActionChip(
                                                  label: Text(s.scheduleStatus('completed')),
                                                  onPressed: () => ref.read(managementSchedulesProvider.notifier).updateStatus(sch.id, 'completed'),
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

            // Tab 2: Vehicles Directory for Monshi (Plate search + category filter)
            Column(
              children: [
                ResponsiveCenter(
                  maxWidth: 960,
                  child: ManagementFilterBar(
                    filter: vehicleFilter,
                    s: s,
                    onChanged: (next) => ref.read(vehicleFilterProvider.notifier).state = next,
                    statusOptions: [
                      ('all', s.allFilter),
                      ('Standard', 'Standard'),
                      ('Luxury', 'Luxury'),
                      ('Sleeper', 'Sleeper'),
                      ('Hiace', 'Hiace'),
                    ],
                  ),
                ),
                Expanded(
                  child: vehiclesAsync.when(
                    loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
                    error: (err, _) => ErrorStateView(
                      message: ref.read(dioClientProvider).parseError(err).message,
                      onRetry: () => ref.read(vehiclesProvider.notifier).refresh(),
                    ),
                    data: (vehicles) => vehicles.isEmpty
                        ? EmptyStateView(icon: Icons.directions_bus_outlined, title: s.noData, subtitle: s.t('کوئی گاڑی نہیں ملی', 'No matching vehicles'))
                        : ResponsiveCenter(
                            maxWidth: 960,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                              itemCount: vehicles.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final v = vehicles[i];
                                return AppInteractiveCard(
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: AppColors.primaryNavy,
                                      child: Icon(Icons.directions_bus_rounded, color: AppColors.goldenAccent),
                                    ),
                                    title: Text('${v.name} (${v.registrationNumber})', style: const TextStyle(fontWeight: FontWeight.w700)),
                                    subtitle: Text(
                                      '${v.busType} • ${v.totalSeats} ${s.seats}'
                                      '${v.ownerDriverName.isNotEmpty ? '\n${s.roleLabel('driver')}: ${v.ownerDriverName} (${v.ownerDriverPhone})' : ''}',
                                    ),
                                    isThreeLine: v.ownerDriverName.isNotEmpty,
                                    trailing: StatusPill(label: v.standName.isNotEmpty ? v.standName : v.busType, color: AppColors.emeraldPrimary),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String val;
  final Color color;
  const _StatChip({required this.label, required this.val, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          Text(val, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
