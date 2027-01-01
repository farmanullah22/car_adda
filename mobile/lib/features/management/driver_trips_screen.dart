import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_strings.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class DriverTripsScreen extends ConsumerWidget {
  const DriverTripsScreen({super.key});

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    BusScheduleModel trip,
    String nextStatus,
  ) async {
    final s = ref.read(stringsProvider);
    try {
      await ref.read(driverTripsProvider.notifier).updateTripStatus(trip.id, nextStatus);
      ref.invalidate(driverDashboardProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${s.t('ٹرپ کی حالت اپڈیٹ ہو گئی', 'Trip status updated')} • ${s.scheduleStatus(nextStatus)}'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.read(dioClientProvider).parseError(e).message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;
    final dashAsync = ref.watch(driverDashboardProvider);
    final tripsAsync = ref.watch(driverTripsProvider);
    final boardAsync = ref.watch(managementSchedulesProvider);
    final settlementsAsync = ref.watch(settlementsProvider);
    final client = ref.read(dioClientProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.t('ڈرائیور ڈیش بورڈ', 'Driver Dashboard')}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            Text(
              '${user?.fullName ?? ''}${user?.standName.isNotEmpty == true ? ' • ${user!.standName}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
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
              ref.invalidate(driverDashboardProvider);
              ref.read(driverTripsProvider.notifier).refresh();
              ref.read(managementSchedulesProvider.notifier).refresh();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(driverDashboardProvider);
          await ref.read(driverTripsProvider.notifier).refresh();
          await ref.read(managementSchedulesProvider.notifier).refresh();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: ResponsiveCenter(
            maxWidth: 960,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                dashAsync.when(
                  loading: () => const ManagementLoadingView(maxWidth: 960, count: 1),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (dash) => _buildDashboardHeader(context, s, dash),
                ),
                const SizedBox(height: 18),
                Text(s.navMyTrips, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                tripsAsync.when(
                  loading: () => const ManagementLoadingView(maxWidth: 960, count: 2),
                  error: (err, _) => ErrorStateView(
                    message: client.parseError(err).message,
                    onRetry: () => ref.read(driverTripsProvider.notifier).refresh(),
                  ),
                  data: (trips) => trips.isEmpty
                      ? EmptyStateView(
                          icon: Icons.alt_route_rounded,
                          title: s.noData,
                          subtitle: s.t('ابھی آپ کو کوئی ٹرپ یا باری نہیں دی گئی', 'No trips or Bari assigned to you yet'),
                        )
                      : Column(
                          children: trips.asMap().entries.map((entry) {
                            final trip = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: AnimatedEntrance(
                                index: entry.key,
                                child: AppInteractiveCard(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: AppColors.emeraldPrimary,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '${s.queueNo} #${trip.queueNumber}',
                                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              '${s.cityName(trip.route.originCity)} → ${s.cityName(trip.route.destinationCity)}',
                                              style: Theme.of(context).textTheme.titleMedium,
                                            ),
                                          ),
                                          StatusPill(
                                            label: s.scheduleStatus(trip.status),
                                            color: scheduleStatusColor(trip.status),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 14,
                                        runSpacing: 4,
                                        children: [
                                          Text(
                                            '${trip.bus.name} (${trip.bus.registrationNumber})',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                          Text(
                                            AppFormatters.dateTime(trip.departureTime),
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                          Text(
                                            '${s.t('بک سیٹیں', 'Seats Booked')}: ${trip.bookedSeats}/${trip.totalSeats}',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () => showPassengerManifestSheet(
                                              context: context,
                                              client: client,
                                              schedule: trip,
                                              s: s,
                                            ),
                                            icon: const Icon(Icons.people_alt_outlined, size: 17),
                                            label: Text(s.viewManifest),
                                          ),
                                          if (trip.status == 'scheduled' || trip.status == 'boarding')
                                            ElevatedButton.icon(
                                              onPressed: () => _updateStatus(context, ref, trip, 'departed'),
                                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                              label: Text(s.t('ٹرپ شروع کریں', 'Start Trip')),
                                            ),
                                          if (trip.status == 'departed')
                                            ElevatedButton.icon(
                                              onPressed: () => _updateStatus(context, ref, trip, 'completed'),
                                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                                              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                                              label: Text(s.t('ٹرپ مکمل کریں', 'Complete Trip')),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 16),
                Text(s.allAddaQueue, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                boardAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (board) {
                    final activeBoard = board.where((b) => b.status != 'cancelled').take(8).toList();
                    if (activeBoard.isEmpty) {
                      return Text(s.noData, style: Theme.of(context).textTheme.bodySmall);
                    }
                    return Column(
                      children: activeBoard.map((sc) {
                        final isMine = sc.driverId == user?.id;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: isMine ? AppColors.emeraldPrimary : AppColors.borderLight,
                              width: isMine ? 1.5 : 1,
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isMine ? AppColors.emeraldPrimary : AppColors.lightBackground,
                              child: Text(
                                '#${sc.queueNumber}',
                                style: TextStyle(
                                  color: isMine ? Colors.white : AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Text('${s.cityName(sc.route.originCity)} → ${s.cityName(sc.route.destinationCity)}'),
                            subtitle: Text('${sc.bus.registrationNumber} • ${AppFormatters.time(sc.departureTime)}'),
                            trailing: StatusPill(
                              label: s.scheduleStatus(sc.status),
                              color: scheduleStatusColor(sc.status),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 16),
                settlementsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (settlements) {
                    if (settlements.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.tripSettlement, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        ...settlements.take(5).map(
                              (stl) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.emeraldPrimary),
                                  title: Text('${s.t('خالص ادائیگی', 'Net Payable')}: ${formatPkrUrdu(stl.netDriverPayoutPkr, s)}'),
                                  subtitle: Text(
                                    '${s.t('کرایہ', 'Fare')}: ${stl.grossFarePkr} • ${s.t('کمیشن', 'Comm')}: ${stl.addaCommissionPkr} • ${s.t('اخراجات', 'Exp')}: ${stl.driverExpensesPkr}',
                                  ),
                                  trailing: StatusPill(label: stl.status.toUpperCase(), color: AppColors.success),
                                ),
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHeader(BuildContext context, AppStrings s, Map<String, dynamic> dash) {
    final stand = dash['stand'] as Map<String, dynamic>?;
    final vehicle = dash['vehicle'] as Map<String, dynamic>?;
    final activeTrip = dash['activeTrip'] as Map<String, dynamic>?;
    final queuePos = dash['queuePosition'];
    final ahead = (dash['waitingAheadCount'] as num?)?.toInt() ?? 0;
    final todayExp = (dash['todayExpensesPkr'] as num?)?.toInt() ?? 0;
    final monthlyExp = (dash['monthlyExpensesPkr'] as num?)?.toInt() ?? 0;
    final vehApproval = vehicle?['approvalStatus']?.toString() ?? 'approved';

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.forestSecondary, AppColors.emeraldPrimary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stand?['name']?.toString() ?? s.t('تفویض شدہ اسٹینڈ', 'Assigned Stand'),
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          vehicle != null
                              ? '${vehicle['name']} • ${vehicle['registrationNumber']}'
                              : s.t('گاڑی منسلک نہیں', 'No Vehicle Linked'),
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.goldAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.goldAccent.withValues(alpha: 0.65)),
                    ),
                    child: Text(
                      vehApproval == 'approved'
                          ? s.approvedLabel
                          : vehApproval == 'rejected'
                              ? s.rejectedLabel
                              : s.pendingLabel,
                      style: const TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.w700, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _MiniStatTile(
                    label: s.queueNo,
                    value: activeTrip != null ? '#${activeTrip['queueNumber']}' : '-',
                  ),
                  const SizedBox(width: 10),
                  _MiniStatTile(
                    label: s.t('قطار پوزیشن', 'Queue Pos'),
                    value: queuePos != null ? '#$queuePos ($ahead ${s.t('آگے', 'ahead')})' : '-',
                  ),
                  const SizedBox(width: 10),
                  _MiniStatTile(
                    label: s.t('حالت', 'Trip Status'),
                    value: activeTrip != null ? s.scheduleStatus(activeTrip['status']?.toString() ?? 'scheduled') : '-',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ManagementKpiCard(
                title: s.t('آج کے اخراجات', 'Today Expenses'),
                value: formatPkrUrdu(todayExp, s),
                icon: Icons.today_rounded,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ManagementKpiCard(
                title: s.t('ماہانہ اخراجات', 'Monthly Expenses'),
                value: formatPkrUrdu(monthlyExp, s),
                icon: Icons.calendar_month_rounded,
                color: AppColors.emeraldPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11)),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
