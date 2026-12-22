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

class ManagerDashboardScreen extends ConsumerStatefulWidget {
  const ManagerDashboardScreen({super.key});

  @override
  ConsumerState<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends ConsumerState<ManagerDashboardScreen> {
  bool _loading = true;
  String? _error;
  ManagementSummaryModel? _summary;
  List<BusScheduleModel> _schedules = [];
  List<TripExpenseModel> _expenses = [];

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
      final res = await client.dio.get('/management/dashboard');
      final data = res.data['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _summary = ManagementSummaryModel.fromJson(data['summary'] as Map<String, dynamic>);
        _schedules = (data['schedules'] as List<dynamic>? ?? [])
            .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _expenses = (data['recentExpenses'] as List<dynamic>? ?? [])
            .map((e) => TripExpenseModel.fromJson(e as Map<String, dynamic>))
            .toList();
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(authProvider).user;
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.appName} — ${s.roleLabel('manager')}',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            Text(
              user?.fullName ?? '',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ManagementLoadingView(maxWidth: 1100, count: 4)
            : _error != null
                ? ErrorStateView(message: _error!, onRetry: _load)
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: ResponsiveCenter(
                      maxWidth: 1120,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedEntrance(index: 0, child: _buildHeroBanner(s)),
                          const SizedBox(height: 16),
                          _buildKpiGrid(context, s),
                          const SizedBox(height: 22),
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 6, child: _buildSchedulesSection(context, s)),
                                const SizedBox(width: 16),
                                Expanded(flex: 5, child: _buildExpensesSection(context, s)),
                              ],
                            )
                          else ...[
                            _buildSchedulesSection(context, s),
                            const SizedBox(height: 20),
                            _buildExpensesSection(context, s),
                          ],
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeroBanner(dynamic s) {
    final sum = _summary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.navyHeroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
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
                s.t('مردان اڈہ — مجموعی خلاصہ', 'Mardan Adda — Operations Overview'),
                style: const TextStyle(
                  color: AppColors.goldenAccent,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${s.t('خالص بچت', 'Net Balance')}: ${formatPkrUrdu(sum?.netRevenuePkr ?? 0, s)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${s.t('عملہ', 'Staff')}: ${sum?.managersCount ?? 0} ${s.roleLabel('manager')} • ${sum?.monshisCount ?? 0} ${s.roleLabel('monshi')} • ${sum?.driversCount ?? 0} ${s.roleLabel('driver')}',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.goldenAccent.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('اڈہ کمیشن', 'Adda Commission'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5),
                ),
                const SizedBox(height: 2),
                Text(
                  formatPkrUrdu(sum?.totalCommissionPkr ?? 0, s),
                  style: const TextStyle(
                    color: AppColors.goldenAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, dynamic s) {
    final sum = _summary;
    return ResponsiveGrid(
      minItemWidth: 165,
      maxColumns: 4,
      spacing: 12,
      mainAxisExtent: 136,
      children: [
        ManagementKpiCard(
          index: 1,
          title: s.t('کل آمدنی', 'Total Revenue'),
          value: formatPkrUrdu(sum?.totalRevenuePkr ?? 0, s),
          icon: Icons.payments_rounded,
          color: AppColors.success,
          subtitle: '${sum?.totalBookings ?? 0} ${s.t('بکنگز', 'Bookings')}',
        ),
        ManagementKpiCard(
          index: 2,
          title: s.t('کل اخراجات', 'Total Expenses'),
          value: formatPkrUrdu(sum?.totalExpensesPkr ?? 0, s),
          icon: Icons.receipt_long_rounded,
          color: AppColors.warning,
          subtitle: '${sum?.pendingExpensesCount ?? 0} ${s.t('زیرِ غور', 'Pending')}',
        ),
        ManagementKpiCard(
          index: 3,
          title: s.t('بسیں اور گاڑیاں', 'Active Fleet'),
          value: '${(sum?.activeBuses ?? 0) + (sum?.activeCars ?? 0)}',
          icon: Icons.directions_bus_rounded,
          color: AppColors.royalBlue,
          subtitle: '${sum?.activeBuses ?? 0} ${s.t('بسیں', 'Buses')} • ${sum?.activeCars ?? 0} ${s.t('کاریں', 'Cars')}',
        ),
        ManagementKpiCard(
          index: 4,
          title: s.t('روٹس اور شیڈول', 'Routes & Trips'),
          value: '${sum?.totalSchedules ?? 0}',
          icon: Icons.alt_route_rounded,
          color: AppColors.primaryNavy,
          subtitle: '${sum?.activeRoutes ?? 0} ${s.t('روٹس', 'Routes')}',
        ),
      ],
    );
  }

  Widget _buildSchedulesSection(BuildContext context, dynamic s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: s.t('آج کی روانگی و باری لسٹ', 'Active Dispatch & Queue')),
        const SizedBox(height: 10),
        if (_schedules.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(child: Text(s.noData)),
            ),
          )
        else
          ..._schedules.take(6).toList().asMap().entries.map(
                (entry) => AnimatedEntrance(
                  index: entry.key + 2,
                  child: _buildScheduleRow(entry.value, s),
                ),
              ),
      ],
    );
  }

  Widget _buildExpensesSection(BuildContext context, dynamic s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: s.t('ڈرائیورز کے حالیہ اخراجات', 'Recent Driver Expenses')),
        const SizedBox(height: 10),
        if (_expenses.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(child: Text(s.noData)),
            ),
          )
        else
          ..._expenses.take(5).toList().asMap().entries.map(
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
            child: Text('#${sch.queueNumber}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
          ),
          title: Text(
            '${s.cityName(sch.route.originCity)} → ${s.cityName(sch.route.destinationCity)}',
            style: const TextStyle(fontWeight: FontWeight.w800),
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
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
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
            style: const TextStyle(fontWeight: FontWeight.w800),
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
