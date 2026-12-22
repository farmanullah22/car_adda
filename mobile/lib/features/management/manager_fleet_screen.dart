import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_widgets.dart';

class ManagerFleetScreen extends ConsumerStatefulWidget {
  const ManagerFleetScreen({super.key});

  @override
  ConsumerState<ManagerFleetScreen> createState() => _ManagerFleetScreenState();
}

class _ManagerFleetScreenState extends ConsumerState<ManagerFleetScreen> {
  bool _loading = true;
  String? _error;
  List<BusScheduleModel> _schedules = [];
  List<BusModel> _buses = [];
  List<BusRouteModel> _routes = [];
  List<CarModel> _cars = [];
  List<AppUser> _drivers = [];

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
      final res = await Future.wait([
        client.dio.get('/management/schedules'),
        client.dio.get('/management/fleet'),
      ]);
      if (!mounted) return;
      final schedList = res[0].data['data']['schedules'] as List<dynamic>? ?? [];
      final fleet = res[1].data['data'] as Map<String, dynamic>;
      setState(() {
        _schedules = schedList.map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>)).toList();
        _buses = (fleet['buses'] as List<dynamic>? ?? []).map((e) => BusModel.fromJson(e as Map<String, dynamic>)).toList();
        _routes = (fleet['routes'] as List<dynamic>? ?? []).map((e) => BusRouteModel.fromJson(e as Map<String, dynamic>)).toList();
        _cars = (fleet['cars'] as List<dynamic>? ?? []).map((e) => CarModel.fromJson(e as Map<String, dynamic>)).toList();
        _drivers = (fleet['drivers'] as List<dynamic>? ?? []).map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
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

  Future<void> _updateScheduleStatus(String scheduleId, String status) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.patch('/management/schedules/$scheduleId/status', data: {'status': status});
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _showCreateScheduleDialog() async {
    final s = ref.read(stringsProvider);
    if (_buses.isEmpty || _routes.isEmpty) return;
    String busId = _buses.first.id;
    String routeId = _routes.first.id;
    String driverId = _drivers.isNotEmpty ? _drivers.first.id : '';
    final priceCtrl = TextEditingController(text: '1200');
    final commCtrl = TextEditingController(text: '300');

    final ok = await showDialog<bool>(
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
                  items: _routes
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
                  items: _buses
                      .map((b) => DropdownMenuItem(value: b.id, child: Text('${b.name} (${b.registrationNumber})')))
                      .toList(),
                  onChanged: (v) => setS(() => busId = v ?? busId),
                ),
                if (_drivers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: driverId,
                    decoration: InputDecoration(labelText: s.roleLabel('driver')),
                    items: _drivers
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
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                final client = ref.read(dioClientProvider);
                try {
                  await client.dio.post('/management/schedules', data: {
                    'busId': busId,
                    'routeId': routeId,
                    'driverId': driverId.isEmpty ? null : driverId,
                    'basePricePkr': int.tryParse(priceCtrl.text) ?? 1200,
                    'addaCommissionPkr': int.tryParse(commCtrl.text) ?? 300,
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
    if (ok == true) _load();
  }

  Future<void> _showAddBusDialog() async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final seatsCtrl = TextEditingController(text: '30');
    String busType = 'Standard';

    final ok = await showDialog<bool>(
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
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                final client = ref.read(dioClientProvider);
                try {
                  await client.dio.post('/management/buses', data: {
                    'name': nameCtrl.text,
                    'registrationNumber': regCtrl.text,
                    'busType': busType,
                    'totalSeats': int.tryParse(seatsCtrl.text) ?? 30,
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
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.navFleet),
          actions: [
            TextButton.icon(
              onPressed: _showAddBusDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(s.t('نئی بس', 'Add Bus')),
            ),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: '${s.t('شیڈول / باری', 'Schedules')} (${_schedules.length})'),
              Tab(text: '${s.t('بسیں / کوچ', 'Buses')} (${_buses.length})'),
              Tab(text: '${s.t('روٹس', 'Routes')} (${_routes.length})'),
              Tab(text: '${s.t('کاریں / وین', 'Cars')} (${_cars.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'manager_fleet_fab',
          onPressed: _showCreateScheduleDialog,
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: AppColors.goldenAccent,
          icon: const Icon(Icons.add_road_rounded),
          label: Text(s.t('نیا شیڈول', 'New Trip')),
        ),
        body: _loading
            ? const ManagementLoadingView(maxWidth: 960, count: 4)
            : _error != null
                ? ErrorStateView(message: _error!, onRetry: _load)
                : TabBarView(
                    children: [
                      _buildSchedulesTab(s),
                      _buildBusesTab(s),
                      _buildRoutesTab(s),
                      _buildCarsTab(s),
                    ],
                  ),
      ),
    );
  }

  Widget _buildSchedulesTab(dynamic s) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ResponsiveCenter(
        maxWidth: 960,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          itemCount: _schedules.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final sch = _schedules[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '#${sch.queueNumber} • ${s.cityName(sch.route.originCity)} → ${s.cityName(sch.route.destinationCity)}',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                        ),
                        StatusPill(label: s.scheduleStatus(sch.status), color: scheduleStatusColor(sch.status)),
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
                            label: Text(s.scheduleStatus(st), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            onPressed: sch.status == st ? null : () => _updateScheduleStatus(sch.id, st),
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
    );
  }

  Widget _buildBusesTab(dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _buses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final b = _buses[i];
          return Card(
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

  Widget _buildRoutesTab(dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _routes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final r = _routes[i];
          return Card(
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

  Widget _buildCarsTab(dynamic s) {
    return ResponsiveCenter(
      maxWidth: 960,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _cars.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final c = _cars[i];
          return Card(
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
