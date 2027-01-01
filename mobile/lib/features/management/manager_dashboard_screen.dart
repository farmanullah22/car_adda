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

class ManagerDashboardScreen extends ConsumerWidget {
  const ManagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;
    final dashAsync = ref.watch(managerDashboardProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.roleLabel('manager')}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            Text(
              '${user?.fullName ?? ''}${user?.addaCode.isNotEmpty == true ? ' • ${user!.addaCode}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => ref.read(languageProvider.notifier).toggle(),
            icon: const Icon(Icons.translate_rounded),
            tooltip: s.languageLabel,
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            onPressed: () => ref.read(managerDashboardProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: dashAsync.when(
        loading: () => const ManagementLoadingView(maxWidth: 1100, count: 4),
        error: (err, _) => ErrorStateView(
          message: ref.read(dioClientProvider).parseError(err).message,
          onRetry: () => ref.read(managerDashboardProvider.notifier).refresh(),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => ref.read(managerDashboardProvider.notifier).refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: ResponsiveCenter(
              maxWidth: 1120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedEntrance(index: 0, child: _buildHeroBanner(s, data)),
                  const SizedBox(height: 16),
                  _buildKpiGrid(s, data.summary),
                  const SizedBox(height: 18),
                  ManagementRevenueChartCard(
                    s: s,
                    daily: data.dailyRevenue,
                    weekly: data.weeklyRevenue,
                    monthly: data.monthlyRevenue,
                    byStand: data.standRevenue,
                  ),
                  const SizedBox(height: 20),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: _buildSchedulesSection(s, data.schedules)),
                        const SizedBox(width: 16),
                        Expanded(flex: 5, child: _buildExpensesSection(s, data.recentExpenses)),
                      ],
                    )
                  else ...[
                    _buildSchedulesSection(s, data.schedules),
                    const SizedBox(height: 20),
                    _buildExpensesSection(s, data.recentExpenses),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner(dynamic s, ManagerDashboardData data) {
    final sum = data.summary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.navyHeroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.addaName.isNotEmpty
                    ? '${data.addaName} (${data.addaCode})'
                    : s.t('مردان اڈہ — مجموعی خلاصہ', 'Mardan Adda — Operations Overview'),
                style: const TextStyle(
                  color: AppColors.goldenAccent,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${s.t('آج کا خالص منافع', "Today's Net Profit")}: ${formatPkrUrdu(sum.todayNetProfitPkr, s)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${s.t('اسٹینڈز', 'Stands')}: ${sum.totalBusStands} • ${sum.monshisCount} ${s.roleLabel('monshi')} • ${sum.driversCount} ${s.roleLabel('driver')}',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12.5),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.goldenAccent.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('کل تصدیق شدہ آمدنی', 'Total Paid Revenue'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11),
                ),
                Text(
                  formatPkrUrdu(sum.totalRevenuePkr, s),
                  style: const TextStyle(
                    color: AppColors.goldenAccent,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(dynamic s, ManagementSummaryModel sum) {
    return ResponsiveGrid(
      minItemWidth: 158,
      maxColumns: 4,
      spacing: 12,
      mainAxisExtent: 128,
      children: [
        ManagementKpiCard(
          index: 1,
          title: s.t('آج کی آمدنی', "Today's Revenue"),
          value: formatPkrUrdu(sum.todayRevenuePkr, s),
          icon: Icons.payments_rounded,
          color: AppColors.success,
          subtitle: '${sum.totalBookings} ${s.t('بکنگز', 'Bookings')}',
        ),
        ManagementKpiCard(
          index: 2,
          title: s.t('آج کے اخراجات', "Today's Expenses"),
          value: formatPkrUrdu(sum.todayExpensesPkr, s),
          icon: Icons.receipt_long_rounded,
          color: AppColors.warning,
          subtitle: '${sum.pendingExpensesCount} ${s.t('زیرِ غور', 'Pending')}',
        ),
        ManagementKpiCard(
          index: 3,
          title: s.navStands,
          value: '${sum.totalBusStands}',
          icon: Icons.storefront_rounded,
          color: AppColors.emeraldPrimary,
          subtitle: '${sum.activeBuses + sum.activeCars} ${s.navVehicles}',
        ),
        ManagementKpiCard(
          index: 4,
          title: s.t('حساب و منظوریاں', 'Pending Actions'),
          value: '${sum.pendingSettlementsCount}',
          icon: Icons.fact_check_rounded,
          color: AppColors.info,
          subtitle: '${sum.pendingStaffCount + sum.pendingVehiclesCount} ${s.t('درخواستیں', 'Approvals')}',
        ),
      ],
    );
  }

  Widget _buildSchedulesSection(dynamic s, List<BusScheduleModel> schedules) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: s.t('آج کی روانگی و باری لسٹ', 'Active Dispatch & Queue')),
        const SizedBox(height: 10),
        if (schedules.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(child: Text(s.noData)),
            ),
          )
        else
          ...schedules.take(6).toList().asMap().entries.map(
                (entry) => AnimatedEntrance(
                  index: entry.key + 2,
                  child: _buildScheduleRow(entry.value, s),
                ),
              ),
      ],
    );
  }

  Widget _buildExpensesSection(dynamic s, List<TripExpenseModel> expenses) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: s.t('ڈرائیورز کے حالیہ اخراجات', 'Recent Driver Expenses')),
        const SizedBox(height: 10),
        if (expenses.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(child: Text(s.noData)),
            ),
          )
        else
          ...expenses.take(5).toList().asMap().entries.map(
                (entry) => AnimatedEntrance(
                  index: entry.key + 2,
                  child: _buildExpenseRow(entry.value, s),
                ),
              ),
      ],
    );
  }

  Widget _buildScheduleRow(BusScheduleModel sch, dynamic s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppInteractiveCard(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryNavy,
            foregroundColor: AppColors.goldenAccent,
            child: Text('#${sch.queueNumber}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
          ),
          title: Text(
            '${s.cityName(sch.route.originCity)} → ${s.cityName(sch.route.destinationCity)}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${sch.bus.name} (${sch.bus.registrationNumber})\n'
            '${s.t('ڈرائیور', 'Driver')}: ${sch.driverName.isEmpty ? s.t('مقرر نہیں', 'Unassigned') : sch.driverName} • ${AppFormatters.time(sch.departureTime)}',
          ),
          isThreeLine: true,
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusPill(label: s.scheduleStatus(sch.status), color: scheduleStatusColor(sch.status)),
              const SizedBox(height: 4),
              Text(
                '${sch.bookedSeats}/${sch.totalSeats} ${s.seats}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseRow(TripExpenseModel exp, dynamic s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppInteractiveCard(
        child: ListTile(
          leading: Icon(Icons.local_gas_station_rounded, color: expenseStatusColor(exp.status)),
          title: Text(
            '${s.expenseCategory(exp.category)} — ${formatPkrUrdu(exp.amountPkr, s)}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${exp.driverName} • ${exp.vehicleLabel}\n${exp.notes}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: exp.notes.isNotEmpty,
          trailing: StatusPill(
            label: s.expenseStatus(exp.status),
            color: expenseStatusColor(exp.status),
          ),
        ),
      ),
    );
  }
}
