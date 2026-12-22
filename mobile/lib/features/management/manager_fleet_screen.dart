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

class ManagerFleetScreen extends ConsumerWidget {
  const ManagerFleetScreen({super.key});

  Future<void> _showCreateScheduleDialog(
    BuildContext context,
    WidgetRef ref,
    ManagementFleetData fleet,
  ) async {
    final s = ref.read(stringsProvider);
    if (fleet.buses.isEmpty || fleet.routes.isEmpty) return;
    String busId = fleet.buses.first.id;
    String routeId = fleet.routes.first.id;
    String driverId = fleet.drivers.isNotEmpty ? fleet.drivers.first.id : '';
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
                  decoration: InputDecoration(labelText: s.t('بس / کوچ', 'Bus / Coach')),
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

  Future<void> _showAddBusDialog(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final seatsCtrl = TextEditingController(text: '30');
    String busType = 'Standard';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('نئی بس / کوچ شامل کریں', 'Add Bus / Coach')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: s.t('گاڑی کا نام', 'Vehicle Name'))),
              const SizedBox(height: 10),
              TextField(controller: regCtrl, decoration: InputDecoration(labelText: s.t('نمبر پلیٹ', 'Registration #'))),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: busType,
                decoration: InputDecoration(labelText: s.t('قسم', 'Type')),
                items: const [
                  DropdownMenuItem(value: 'Standard', child: Text('Standard / Hiace')),
                  DropdownMenuItem(value: 'Executive', child: Text('Executive')),
                  DropdownMenuItem(value: 'Luxury', child: Text('Luxury')),
                  DropdownMenuItem(value: 'Sleeper', child: Text('Sleeper')),
                ],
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
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementFleetProvider.notifier).createBus({
                    'name': nameCtrl.text,
                    'registrationNumber': regCtrl.text,
                    'busType': busType,
                    'totalSeats': int.tryParse(seatsCtrl.text) ?? 30,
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
    final schedulesAsync = ref.watch(managementSchedulesProvider);
    final fleetAsync = ref.watch(managementFleetProvider);
    final filter = ref.watch(scheduleFilterProvider);

    final schedulesCount = schedulesAsync.valueOrNull?.length ?? 0;
    final busesCount = fleetAsync.valueOrNull?.buses.length ?? 0;
    final routesCount = fleetAsync.valueOrNull?.routes.length ?? 0;
    final carsCount = fleetAsync.valueOrNull?.cars.length ?? 0;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.navFleet),
          actions: [
            TextButton.icon(
              onPressed: () => _showAddBusDialog(context, ref),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(s.t('نئی بس', 'Add Bus')),
            ),
            IconButton(
              onPressed: () {
                ref.read(managementSchedulesProvider.notifier).refresh();
                ref.read(managementFleetProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: '${s.t('شیڈول / باری', 'Schedules')} ($schedulesCount)'),
              Tab(text: '${s.t('بسیں / کوچ', 'Buses')} ($busesCount)'),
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
                                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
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
                                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              for (final st in ['boarding', 'departed', 'completed', 'cancelled'])
                                                ActionChip(
                                                  label: Text(s.scheduleStatus(st),
                                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                                  onPressed: sch.status == st
                                                      ? null
                                                      : () => ref
                                                          .read(managementSchedulesProvider.notifier)
                                                          .updateStatus(sch.id, st),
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
            fleetAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 960, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(managementFleetProvider.notifier).refresh(),
              ),
              data: (fleet) => _buildBusesTab(fleet.buses, s),
            ),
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

  Widget _buildBusesTab(List<BusModel> buses, dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: buses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final b = buses[i];
          return AppInteractiveCard(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryNavy,
                child: Icon(Icons.directions_bus_rounded, color: AppColors.goldenAccent),
              ),
              title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${b.registrationNumber} • ${b.busType} • ${b.totalSeats} ${s.seats}'),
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
                backgroundColor: AppColors.royalBlue,
                child: Icon(Icons.alt_route_rounded, color: Colors.white),
              ),
              title: Text('${s.cityName(r.originCity)} → ${s.cityName(r.destinationCity)}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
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
                backgroundColor: Color(0xFF0F766E),
                child: Icon(Icons.directions_car_rounded, color: Colors.white),
              ),
              title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${c.registrationNumber} • ${s.cityName(c.city)} • ${formatPkrUrdu(c.pricePerDayPkr, s)}/day'),
            ),
          );
        },
      ),
    );
  }
}
