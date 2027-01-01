import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class MonshiBookingsScreen extends ConsumerWidget {
  const MonshiBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final filter = ref.watch(bookingFilterProvider);
    final bookingsAsync = ref.watch(managementBookingsProvider);
    final busCount = bookingsAsync.valueOrNull?.busBookings.length ?? 0;
    final carCount = bookingsAsync.valueOrNull?.carBookings.length ?? 0;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.navBookings),
          actions: [
            IconButton(
              onPressed: () => ref.read(managementBookingsProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: '${s.t('بس ٹکٹ / پرچیاں', 'Bus Tickets')} ($busCount)'),
              Tab(text: '${s.t('کار بکنگز', 'Car Bookings')} ($carCount)'),
            ],
          ),
        ),
        body: Column(
          children: [
            ResponsiveCenter(
              maxWidth: 920,
              child: ManagementFilterBar(
                filter: filter,
                s: s,
                onChanged: (next) => ref.read(bookingFilterProvider.notifier).state = next,
                statusOptions: [
                  ('all', s.allFilter),
                  ('paid', s.paymentStatus('paid')),
                  ('pending_counter', s.paymentStatus('pending_counter')),
                ],
              ),
            ),
            Expanded(
              child: bookingsAsync.when(
                loading: () => const ManagementLoadingView(maxWidth: 920, count: 4),
                error: (err, _) => ErrorStateView(
                  message: ref.read(dioClientProvider).parseError(err).message,
                  onRetry: () => ref.read(managementBookingsProvider.notifier).refresh(),
                ),
                data: (data) => TabBarView(
                  children: [
                    _buildBusList(context, ref, data.busBookings, s),
                    _buildCarList(context, ref, data.carBookings, s),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusList(
    BuildContext context,
    WidgetRef ref,
    List<BusBookingModel> busBookings,
    dynamic s,
  ) {
    if (busBookings.isEmpty) return Center(child: Text(s.noData));
    return RefreshIndicator(
      onRefresh: () => ref.read(managementBookingsProvider.notifier).refresh(),
      child: ResponsiveCenter(
        maxWidth: 920,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: busBookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final b = busBookings[i];
            final isPaid = b.paymentStatus == 'paid';
            final isCancelled = b.status == 'cancelled';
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
                        Text(b.bookingCode, style: const TextStyle(fontWeight: FontWeight.w700)),
                        StatusPill(
                          label: isCancelled ? s.scheduleStatus('cancelled') : s.paymentStatus(b.paymentStatus),
                          color: isCancelled ? AppColors.error : (isPaid ? AppColors.success : AppColors.warning),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${b.contactName} (${b.contactPhone}) • ${s.seats}: ${b.seatNumbers.join(', ')}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${s.cityName(b.schedule?.route.originCity ?? '')} → ${s.cityName(b.schedule?.route.destinationCity ?? '')} • ${formatPkrUrdu(b.totalPkr, s)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.bookingConfirmation,
                            arguments: {
                              'bookingType': 'bus',
                              'booking': {
                                'bookingCode': b.bookingCode,
                                'totalPkr': b.totalPkr,
                                'status': b.status,
                                'paymentStatus': b.paymentStatus,
                                'seatNumbers': b.seatNumbers,
                                'qrPayload': b.qrPayload.isNotEmpty ? b.qrPayload : b.bookingCode,
                                'schedule': {
                                  'route': {
                                    'originCity': b.schedule?.route.originCity ?? 'Mardan',
                                    'destinationCity': b.schedule?.route.destinationCity ?? '',
                                  },
                                },
                              },
                            },
                          ),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(110, 36)),
                          icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                          label: Text(s.t('پرچی / QR', 'Parchi / QR')),
                        ),
                        if (!isPaid && !isCancelled)
                          ElevatedButton.icon(
                            onPressed: () => ref.read(managementBookingsProvider.notifier).settleBooking(b.id, 'bus'),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, minimumSize: const Size(120, 36)),
                            icon: const Icon(Icons.payments_rounded, size: 17),
                            label: Text(s.settleCash),
                          ),
                        if (!isCancelled)
                          OutlinedButton.icon(
                            onPressed: () => ref.read(managementBookingsProvider.notifier).cancelBooking(b.id, 'bus'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size(90, 36)),
                            icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.error),
                            label: Text(s.cancel, style: const TextStyle(color: AppColors.error)),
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

  Widget _buildCarList(BuildContext context, WidgetRef ref, List<CarBookingModel> carBookings, dynamic s) {
    if (carBookings.isEmpty) return Center(child: Text(s.noData));
    return RefreshIndicator(
      onRefresh: () => ref.read(managementBookingsProvider.notifier).refresh(),
      child: ResponsiveCenter(
        maxWidth: 920,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: carBookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final c = carBookings[i];
            final isPaid = c.paymentStatus == 'paid';
            final isCancelled = c.status == 'cancelled';
            return AppInteractiveCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${c.bookingCode} • ${c.car?.name ?? 'Car'}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      StatusPill(
                        label: isCancelled ? s.scheduleStatus('cancelled') : s.paymentStatus(c.paymentStatus),
                        color: isCancelled ? AppColors.error : (isPaid ? AppColors.success : AppColors.warning),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('${c.pickupLocation} → ${c.destination} • ${formatPkrUrdu(c.totalPkr, s)}'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.bookingConfirmation,
                          arguments: {
                            'bookingType': 'car',
                            'booking': {
                              'bookingCode': c.bookingCode,
                              'totalPkr': c.totalPkr,
                              'status': c.status,
                              'paymentStatus': c.paymentStatus,
                              'pickupLocation': c.pickupLocation,
                              'destination': c.destination,
                              'withDriver': c.withDriver,
                              'qrPayload': c.qrPayload.isNotEmpty ? c.qrPayload : c.bookingCode,
                              'car': {'name': c.car?.name ?? 'Car'},
                            },
                          },
                        ),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(110, 36)),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                        label: Text(s.t('پرچی / QR', 'Parchi / QR')),
                      ),
                      if (!isPaid && !isCancelled)
                        ElevatedButton.icon(
                          onPressed: () => ref.read(managementBookingsProvider.notifier).settleBooking(c.id, 'car'),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, minimumSize: const Size(120, 36)),
                          icon: const Icon(Icons.payments_rounded, size: 17),
                          label: Text(s.settleCash),
                        ),
                      if (!isCancelled)
                        OutlinedButton.icon(
                          onPressed: () => ref.read(managementBookingsProvider.notifier).cancelBooking(c.id, 'car'),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(90, 36)),
                          icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.error),
                          label: Text(s.cancel, style: const TextStyle(color: AppColors.error)),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
