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

class DriverTripsScreen extends ConsumerWidget {
  const DriverTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;
    final tripsAsync = ref.watch(driverTripsProvider);
    final settlementsMap = {
      for (final st in (ref.watch(settlementsProvider).valueOrNull ?? <TripSettlementModel>[]))
        st.scheduleId: st,
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.navMyTrips}',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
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
          IconButton(
            onPressed: () {
              ref.read(driverTripsProvider.notifier).refresh();
              ref.read(settlementsProvider.notifier).refresh();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: tripsAsync.when(
        loading: () => const ManagementLoadingView(maxWidth: 900, count: 4),
        error: (err, _) => ErrorStateView(
          message: ref.read(dioClientProvider).parseError(err).message,
          onRetry: () => ref.read(driverTripsProvider.notifier).refresh(),
        ),
        data: (trips) => RefreshIndicator(
          onRefresh: () async {
            await ref.read(driverTripsProvider.notifier).refresh();
            await ref.read(settlementsProvider.notifier).refresh();
          },
          child: ResponsiveCenter(
            maxWidth: 900,
            child: trips.isEmpty
                ? EmptyStateView(
                    icon: Icons.directions_bus_outlined,
                    title: s.noData,
                    subtitle: s.t('ابھی کوئی ٹرپ تفویض نہیں کیا گیا', 'No assigned trips yet'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: trips.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final trip = trips[i];
                      final settlement = settlementsMap[trip.id];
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
                              if (settlement != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.royalBlue.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${s.t('ٹرپ حساب', 'Net Payout')}: ${formatPkrUrdu(settlement.netDriverPayoutPkr, s)}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.royalBlue,
                                        ),
                                      ),
                                      StatusPill(
                                        label: settlement.status == 'settled'
                                            ? s.settled
                                            : s.t('حساب باقی', 'Pending'),
                                        color: settlement.status == 'settled'
                                            ? AppColors.success
                                            : AppColors.warning,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
                                      onPressed: () => ref
                                          .read(driverTripsProvider.notifier)
                                          .updateTripStatus(trip.id, 'departed'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.royalBlue,
                                        minimumSize: const Size(130, 40),
                                      ),
                                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                      label: Text(s.t('سفر شروع کریں', 'Start Trip')),
                                    ),
                                  if (trip.status == 'departed')
                                    ElevatedButton.icon(
                                      onPressed: () => ref
                                          .read(driverTripsProvider.notifier)
                                          .updateTripStatus(trip.id, 'completed'),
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
      ),
    );
  }
}
