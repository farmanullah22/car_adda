import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';
import 'manager_stands_screen.dart';

class ManagerFleetScreen extends ConsumerWidget {
  const ManagerFleetScreen({super.key});

  Future<void> _showCreateScheduleDialog(
    BuildContext context,
    WidgetRef ref,
    ManagementFleetData fleet,
  ) async {
    final s = ref.read(stringsProvider);
    if (fleet.buses.isEmpty || fleet.routes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('پہلے کم از کم ایک بس اور روٹ شامل کریں', 'Add at least one Bus and Route first'))),
      );
      return;
    }
    String busId = fleet.buses.first.id;
    String routeId = fleet.routes.first.id;
    String driverId = fleet.drivers.isNotEmpty ? fleet.drivers.first.id : '';
    String standId = fleet.stands.isNotEmpty ? fleet.stands.first.id : '';
    final priceCtrl = TextEditingController(text: '1200');
    final commCtrl = TextEditingController(text: '300');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('نیا ٹرپ / باری شامل کریں', 'Create Trip Schedule')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (fleet.stands.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: standId,
                    decoration: InputDecoration(labelText: s.selectStandLabel),
                    items: fleet.stands
                        .map((st) => DropdownMenuItem(value: st.id, child: Text('${st.name} (${st.code})')))
                        .toList(),
                    onChanged: (v) => setS(() => standId = v ?? standId),
                  ),
                  const SizedBox(height: 10),
                ],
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
                DropdownButtonFormField<String>(
                  initialValue: busId,
                  decoration: InputDecoration(labelText: s.t('بس / کوچ', 'Bus / Vehicle')),
                  items: fleet.buses
                      .map((b) => DropdownMenuItem(value: b.id, child: Text('${b.name} (${b.registrationNumber})')))
                      .toList(),
                  onChanged: (v) => setS(() => busId = v ?? busId),
                ),
                if (fleet.drivers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: driverId,
                    decoration: InputDecoration(labelText: s.roleLabel('driver')),
                    items: fleet.drivers
                        .map((d) => DropdownMenuItem(value: d.id, child: Text(d.fullName)))
                        .toList(),
                    onChanged: (v) => setS(() => driverId = v ?? driverId),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('سیٹ کرایہ (روپے)', 'Fare (PKR)')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('اڈہ کمیشن (روپے)', 'Adda Commission (PKR)')),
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
                    if (standId.isNotEmpty) 'standId': standId,
                    'driverId': driverId.isEmpty ? null : driverId,
                    'basePricePkr': int.tryParse(priceCtrl.text) ?? 1200,
                    'addaCommissionPkr': int.tryParse(commCtrl.text) ?? 300,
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

  Future<void> _showAddBusDialog(BuildContext context, WidgetRef ref, List<StandModel> stands) async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final seatsCtrl = TextEditingController(text: '30');
    String busType = 'Standard';
    String standId = stands.isNotEmpty ? stands.first.id : '';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('نئی بس / گاڑی شامل کریں', 'Add Vehicle / Coach')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (stands.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: standId,
                    decoration: InputDecoration(labelText: s.selectStandLabel),
                    items: stands.map((st) => DropdownMenuItem(value: st.id, child: Text('${st.name} (${st.code})'))).toList(),
                    onChanged: (v) => setS(() => standId = v ?? standId),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.t('گاڑی کا نام', 'Vehicle Name'))),
                const SizedBox(height: 10),
                TextField(controller: regCtrl, decoration: InputDecoration(labelText: s.t('نمبر پلیٹ', 'Registration #'))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: busType,
                  decoration: InputDecoration(labelText: s.t('قسم', 'Category')),
                  items: const ['Standard', 'Executive', 'Luxury', 'Sleeper', 'Hiace', 'Van', 'Coaster']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setS(() => busType = v ?? 'Standard'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: seatsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('کل سیٹیں', 'Total Seats')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementFleetProvider.notifier).createBus({
                    'name': nameCtrl.text,
                    'registrationNumber': regCtrl.text,
                    'busType': busType,
                    if (standId.isNotEmpty) 'standId': standId,
                    'totalSeats': int.tryParse(seatsCtrl.text) ?? 30,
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

  Future<void> _showAddRouteDialog(BuildContext context, WidgetRef ref, List<StandModel> stands) async {
    final s = ref.read(stringsProvider);
    final originCtrl = TextEditingController(text: 'Mardan');
    final destCtrl = TextEditingController();
    final distCtrl = TextEditingController(text: '120');
    final durCtrl = TextEditingController(text: '110');
    String standId = stands.isNotEmpty ? stands.first.id : '';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('نیا روٹ شامل کریں', 'Add Route')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: originCtrl, decoration: InputDecoration(labelText: s.fromCity)),
              const SizedBox(height: 10),
              TextField(controller: destCtrl, decoration: InputDecoration(labelText: s.toCity)),
              const SizedBox(height: 10),
              TextField(controller: distCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('فاصلہ (کلومیٹر)', 'Distance (km)'))),
              const SizedBox(height: 10),
              TextField(controller: durCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('دورانیہ (منٹ)', 'Duration (min)'))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(managementFleetProvider.notifier).createRoute({
                  'originCity': originCtrl.text.trim(),
                  'destinationCity': destCtrl.text.trim(),
                  if (standId.isNotEmpty) 'standId': standId,
                  'distanceKm': int.tryParse(distCtrl.text) ?? 90,
                  'estimatedDurationMinutes': int.tryParse(durCtrl.text) ?? 90,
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
    );
  }

  Future<void> _showAddCarDialog(BuildContext context, WidgetRef ref, List<StandModel> stands) async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: '7500');
    String category = 'Sedan';
    String standId = stands.isNotEmpty ? stands.first.id : '';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('نئی کار / وین شامل کریں', 'Add Car / Cab')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.t('کار کا نام', 'Car Name (e.g. Corolla GLi)'))),
                const SizedBox(height: 10),
                TextField(controller: regCtrl, decoration: InputDecoration(labelText: s.t('نمبر پلیٹ', 'Plate #'))),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: InputDecoration(labelText: s.t('کیٹیگری', 'Category')),
                  items: const ['Economy', 'Sedan', 'SUV', 'Luxury', 'Family']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setS(() => category = v ?? 'Sedan'),
                ),
                const SizedBox(height: 10),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('یومیہ کرایہ (روپے)', 'Daily Rate (PKR)'))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementFleetProvider.notifier).createCar({
                    'name': nameCtrl.text.trim(),
                    'registrationNumber': regCtrl.text.trim(),
                    'category': category,
                    if (standId.isNotEmpty) 'standId': standId,
                    'pricePerDayPkr': int.tryParse(priceCtrl.text) ?? 7500,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final schedulesAsync = ref.watch(managementSchedulesProvider);
    final fleetAsync = ref.watch(managementFleetProvider);
    final vehiclesAsync = ref.watch(vehiclesProvider);
    final standsAsync = ref.watch(standsProvider);
    final filter = ref.watch(scheduleFilterProvider);

    final schedulesCount = schedulesAsync.valueOrNull?.length ?? 0;
    final vehiclesList = vehiclesAsync.valueOrNull ?? const <BusModel>[];
    final standsCount = standsAsync.valueOrNull?.length ?? 0;
    final routesCount = fleetAsync.valueOrNull?.routes.length ?? 0;
    final carsCount = fleetAsync.valueOrNull?.cars.length ?? 0;
    final standsList = fleetAsync.valueOrNull?.stands ?? const <StandModel>[];

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.navFleet),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.add_circle_outline_rounded),
              onSelected: (v) {
                if (v == 'bus') _showAddBusDialog(context, ref, standsList);
                if (v == 'route') _showAddRouteDialog(context, ref, standsList);
                if (v == 'car') _showAddCarDialog(context, ref, standsList);
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'bus', child: Text(s.t('نئی بس / گاڑی', 'Add Bus / Vehicle'))),
                PopupMenuItem(value: 'route', child: Text(s.t('نیا روٹ', 'Add Route'))),
                PopupMenuItem(value: 'car', child: Text(s.t('نئی کار / وین', 'Add Car'))),
              ],
            ),
            IconButton(
              onPressed: () {
                ref.read(managementSchedulesProvider.notifier).refresh();
                ref.read(managementFleetProvider.notifier).refresh();
                ref.read(vehiclesProvider.notifier).refresh();
                ref.read(standsProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: '${s.t('شیڈول / باری', 'Schedules')} ($schedulesCount)'),
              Tab(text: '${s.navVehicles} (${vehiclesList.length})'),
              Tab(text: '${s.navStands} ($standsCount)'),
              Tab(text: '${s.t('روٹس', 'Routes')} ($routesCount)'),
              Tab(text: '${s.t('کاریں / وین', 'Cars')} ($carsCount)'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'manager_fleet_fab',
          onPressed: fleetAsync.valueOrNull == null
              ? null
              : () => _showCreateScheduleDialog(context, ref, fleetAsync.valueOrNull!),
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: AppColors.goldenAccent,
          icon: const Icon(Icons.add_road_rounded),
          label: Text(s.t('نیا شیڈول', 'New Trip')),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                ResponsiveCenter(
                  maxWidth: 960,
                  child: ManagementFilterBar(
                    filter: filter,
                    s: s,
                    onChanged: (next) => ref.read(scheduleFilterProvider.notifier).state = next,
                    statusOptions: [
                      ('all', s.t('سب اسٹیٹس', 'All Status')),
                      ('scheduled', s.scheduleStatus('scheduled')),
                      ('boarding', s.scheduleStatus('boarding')),
                      ('departed', s.scheduleStatus('departed')),
                      ('completed', s.scheduleStatus('completed')),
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
                            subtitle: s.t('فلٹر تبدیل کر کے دوبارہ دیکھیں', 'Try adjusting your search or date filter'),
                          )
                        : RefreshIndicator(
                            onRefresh: () => ref.read(managementSchedulesProvider.notifier).refresh(),
                            child: ResponsiveCenter(
                              maxWidth: 960,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                                itemCount: schedules.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final sch = schedules[i];
                                  return AnimatedEntrance(
                                    index: i,
                                    child: AppInteractiveCard(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '#${sch.queueNumber} • ${s.cityName(sch.route.originCity)} → ${s.cityName(sch.route.destinationCity)}',
                                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                                ),
                                              ),
                                              StatusPill(
                                                label: s.scheduleStatus(sch.status),
                                                color: scheduleStatusColor(sch.status),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text('${sch.bus.name} (${sch.bus.registrationNumber}) • ${AppFormatters.dateTime(sch.departureTime)}'),
                                          Text(
                                            '${s.t('ڈرائیور', 'Driver')}: ${sch.driverName.isEmpty ? s.t('مقرر نہیں', 'Unassigned') : sch.driverName} • ${s.booked}: ${sch.bookedSeats}/${sch.totalSeats}',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              for (final st in ['boarding', 'departed', 'completed', 'cancelled'])
                                                ActionChip(
                                                  label: Text(s.scheduleStatus(st), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                                  onPressed: sch.status == st
                                                      ? null
                                                      : () => ref.read(managementSchedulesProvider.notifier).updateStatus(sch.id, st),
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
            vehiclesAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(vehiclesProvider.notifier).refresh(),
              ),
              data: (vehicles) => _buildVehiclesTab(context, ref, vehicles, s),
            ),
            const ManagerStandsView(),
            fleetAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(managementFleetProvider.notifier).refresh(),
              ),
              data: (fleet) => _buildRoutesTab(fleet.routes, s),
            ),
            fleetAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(managementFleetProvider.notifier).refresh(),
              ),
              data: (fleet) => _buildCarsTab(fleet.cars, s),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehiclesTab(BuildContext context, WidgetRef ref, List<BusModel> vehicles, dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: vehicles.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final b = vehicles[i];
          final isPending = b.approvalStatus == 'pending';
          return AppInteractiveCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primaryNavy,
                    child: Icon(Icons.directions_bus_rounded, color: AppColors.goldenAccent),
                  ),
                  title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${b.registrationNumber} • ${b.busType} • ${b.totalSeats} ${s.seats}'
                    '${b.standName.isNotEmpty ? '\n${b.standName}' : ''}'
                    '${b.ownerDriverName.isNotEmpty ? ' • ${b.ownerDriverName}' : ''}',
                  ),
                  trailing: StatusPill(
                    label: b.approvalStatus == 'approved'
                        ? s.approvedLabel
                        : b.approvalStatus == 'rejected'
                            ? s.rejectedLabel
                            : s.pendingLabel,
                    color: b.approvalStatus == 'approved'
                        ? AppColors.success
                        : b.approvalStatus == 'rejected'
                            ? AppColors.error
                            : AppColors.warning,
                  ),
                ),
                if (isPending) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => ref.read(vehiclesProvider.notifier).updateApproval(b.id, 'approved'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, minimumSize: const Size(110, 36)),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: Text(s.approve),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => ref.read(vehiclesProvider.notifier).updateApproval(b.id, 'rejected'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(100, 36)),
                        icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                        label: Text(s.reject, style: const TextStyle(color: AppColors.error)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRoutesTab(List<BusRouteModel> routes, dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: routes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final r = routes[i];
          return AppInteractiveCard(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.emeraldPrimary,
                child: Icon(Icons.alt_route_rounded, color: Colors.white),
              ),
              title: Text('${s.cityName(r.originCity)} → ${s.cityName(r.destinationCity)}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${r.distanceKm} km • ${AppFormatters.durationFromMinutes(r.estimatedDurationMinutes)}'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCarsTab(List<CarModel> cars, dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: cars.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final c = cars[i];
          return AppInteractiveCard(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.forestSecondary,
                child: Icon(Icons.directions_car_rounded, color: AppColors.goldAccent),
              ),
              title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${c.registrationNumber} • ${s.cityName(c.city)} • ${formatPkrUrdu(c.pricePerDayPkr, s)}/day'),
            ),
          );
        },
      ),
    );
  }
}
