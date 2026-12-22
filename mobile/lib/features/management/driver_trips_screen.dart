import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_widgets.dart';

class DriverTripsScreen extends ConsumerStatefulWidget {
  const DriverTripsScreen({super.key});

  @override
  ConsumerState<DriverTripsScreen> createState() => _DriverTripsScreenState();
}

class _DriverTripsScreenState extends ConsumerState<DriverTripsScreen> {
  bool _loading = true;
  String? _error;
  List<BusScheduleModel> _trips = [];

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
      final res = await client.dio.get('/management/driver/trips');
      final list = res.data['data']['trips'] as List<dynamic>? ?? [];
      if (!mounted) return;
      setState(() {
        _trips = list.map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>)).toList();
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

  Future<void> _updateStatus(String scheduleId, String status) async {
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.navMyTrips}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            Text(
              '${s.roleLabel('driver')}: ${user?.fullName ?? ''}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => ref.read(languageProvider.notifier).toggle(),
            icon: const Icon(Icons.translate_rounded),
          ),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ManagementLoadingView(maxWidth: 900, count: 4)
            : _error != null
                ? ErrorStateView(message: _error!, onRetry: _load)
                : ResponsiveCenter(
                    maxWidth: 900,
                    child: _trips.isEmpty
                        ? EmptyStateView(
                            icon: Icons.directions_bus_outlined,
                            title: s.noData,
                            subtitle: s.t('ابھی کوئی ٹرپ تفویض نہیں کیا گیا', 'No assigned trips yet'),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _trips.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final trip = _trips[i];
                              return AnimatedEntrance(
                                index: i,
                                child: AppInteractiveCard(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '#${trip.queueNumber} • ${s.cityName(trip.route.originCity)} → ${s.cityName(trip.route.destinationCity)}',
                                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                                            ),
                                          ),
                                          StatusPill(
                                            label: s.scheduleStatus(trip.status),
                                            color: scheduleStatusColor(trip.status),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${trip.bus.name} (${trip.bus.registrationNumber})',
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${s.t('روانگی', 'Departure')}: ${AppFormatters.dateTime(trip.departureTime)} • '
                                        '${s.t('مسافر', 'Passengers')}: ${trip.bookedSeats}/${trip.totalSeats}',
                                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () => showPassengerManifestSheet(
                                              context: context,
                                              client: ref.read(dioClientProvider),
                                              schedule: trip,
                                              s: s,
                                            ),
                                            style: OutlinedButton.styleFrom(minimumSize: const Size(140, 40)),
                                            icon: const Icon(Icons.groups_rounded, size: 17),
                                            label: Text(s.viewManifest),
                                          ),
                                          if (trip.status == 'scheduled' || trip.status == 'boarding')
                                            ElevatedButton.icon(
                                              onPressed: () => _updateStatus(trip.id, 'departed'),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.royalBlue,
                                                minimumSize: const Size(130, 40),
                                              ),
                                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                              label: Text(s.t('سفر شروع کریں', 'Start Trip')),
                                            ),
                                          if (trip.status == 'departed')
                                            ElevatedButton.icon(
                                              onPressed: () => _updateStatus(trip.id, 'completed'),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.success,
                                                minimumSize: const Size(130, 40),
                                              ),
                                              icon: const Icon(Icons.flag_rounded, size: 18),
                                              label: Text(s.t('سفر مکمل', 'Complete Trip')),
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
    );
  }
}
