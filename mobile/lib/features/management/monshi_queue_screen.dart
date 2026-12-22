import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_widgets.dart';

class MonshiQueueScreen extends ConsumerStatefulWidget {
  const MonshiQueueScreen({super.key});

  @override
  ConsumerState<MonshiQueueScreen> createState() => _MonshiQueueScreenState();
}

class _MonshiQueueScreenState extends ConsumerState<MonshiQueueScreen> {
  bool _loading = true;
  String? _error;
  List<BusScheduleModel> _schedules = [];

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
      final res = await client.dio.get('/management/schedules');
      final list = res.data['data']['schedules'] as List<dynamic>? ?? [];
      if (!mounted) return;
      setState(() {
        _schedules = list.map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>)).toList();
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

  Future<void> _updateStatus(String id, String status) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.patch('/management/schedules/$id/status', data: {'status': status});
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
            Text('${s.appName} — ${s.navQueue}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            Text(
              '${s.roleLabel('monshi')}: ${user?.fullName ?? ''}',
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
            ? const ManagementLoadingView(maxWidth: 960, count: 4)
            : _error != null
                ? ErrorStateView(message: _error!, onRetry: _load)
                : ResponsiveCenter(
                    maxWidth: 960,
                    child: _schedules.isEmpty
                        ? EmptyStateView(
                            icon: Icons.directions_bus_outlined,
                            title: s.noData,
                            subtitle: s.t('ابھی کوئی گاڑی باری میں نہیں ہے', 'No schedules in departure queue yet'),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _schedules.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final sch = _schedules[i];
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
                                              onPressed: () => _updateStatus(sch.id, 'boarding'),
                                            ),
                                          if (sch.status == 'scheduled' || sch.status == 'boarding')
                                            ActionChip(
                                              label: Text(s.scheduleStatus('departed')),
                                              onPressed: () => _updateStatus(sch.id, 'departed'),
                                            ),
                                          if (sch.status == 'departed')
                                            ActionChip(
                                              label: Text(s.scheduleStatus('completed')),
                                              onPressed: () => _updateStatus(sch.id, 'completed'),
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
