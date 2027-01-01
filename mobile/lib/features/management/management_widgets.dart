import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_strings.dart';
import '../../core/models/travel_models.dart';
import '../../core/network/dio_client.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';

class ManagementRevenueChartCard extends StatefulWidget {
  final AppStrings s;
  final List<ChartPointModel> daily;
  final List<ChartPointModel> weekly;
  final List<ChartPointModel> monthly;
  final List<ChartPointModel> byStand;

  const ManagementRevenueChartCard({
    super.key,
    required this.s,
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.byStand,
  });

  @override
  State<ManagementRevenueChartCard> createState() => _ManagementRevenueChartCardState();
}

class _ManagementRevenueChartCardState extends State<ManagementRevenueChartCard> {
  String _tab = 'daily';

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final data = _tab == 'daily'
        ? widget.daily
        : _tab == 'weekly'
            ? widget.weekly
            : _tab == 'monthly'
                ? widget.monthly
                : widget.byStand;

    int maxVal = 1000;
    for (final pt in data) {
      if (pt.revenue > maxVal) maxVal = pt.revenue;
      if (pt.expenses > maxVal) maxVal = pt.expenses;
    }

    return AppInteractiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                s.t('آمدنی اور اخراجات کے چارٹس', 'Revenue & Stand Analytics'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final opt in [
                    ('daily', s.t('یومیہ', 'Daily')),
                    ('weekly', s.t('ہفتہ وار', 'Weekly')),
                    ('monthly', s.t('ماہانہ', 'Monthly')),
                    ('stand', s.t('اسٹینڈ وار', 'By Stand')),
                  ])
                    ChoiceChip(
                      label: Text(opt.$2, style: const TextStyle(fontSize: 11.5)),
                      selected: _tab == opt.$1,
                      labelStyle: TextStyle(
                        color: _tab == opt.$1 ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _tab = opt.$1),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (data.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text(s.noData, style: Theme.of(context).textTheme.bodySmall)),
            )
          else ...[
            SizedBox(
              height: 148,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: data.map((pt) {
                  final revH = (pt.revenue / maxVal * 104).clamp(4.0, 104.0);
                  final expH = (pt.expenses / maxVal * 104).clamp(2.0, 104.0);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Tooltip(
                        message: '${pt.label}\nRev: ${AppFormatters.pkr(pt.revenue)}\nExp: ${AppFormatters.pkr(pt.expenses)}',
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  width: 10,
                                  height: revH,
                                  decoration: BoxDecoration(
                                    color: AppColors.emeraldPrimary,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  width: 8,
                                  height: expH,
                                  decoration: const BoxDecoration(
                                    color: AppColors.goldAccent,
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              pt.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.emeraldPrimary, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 5),
                Text(s.t('آمدنی', 'Revenue'), style: const TextStyle(fontSize: 11.5)),
                const SizedBox(width: 14),
                Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.goldAccent, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 5),
                Text(s.t('منظور اخراجات', 'Expenses'), style: const TextStyle(fontSize: 11.5)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class ManagementKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final int index;

  const ManagementKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedEntrance(
      index: index,
      child: AppInteractiveCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w900),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              )
            else
              const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

class ManagementLoadingView extends StatelessWidget {
  final double maxWidth;
  final int count;

  const ManagementLoadingView({super.key, this.maxWidth = 960, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ResponsiveCenter(
        maxWidth: maxWidth,
        child: ShimmerCardList(count: count, height: 116),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const StatusPill({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
      ),
    );
  }
}

Color scheduleStatusColor(String status) {
  switch (status) {
    case 'boarding':
      return AppColors.warning;
    case 'departed':
      return AppColors.royalBlue;
    case 'completed':
      return AppColors.success;
    case 'cancelled':
      return AppColors.error;
    default:
      return AppColors.primaryNavy;
  }
}

Color expenseStatusColor(String status) {
  switch (status) {
    case 'approved':
      return AppColors.success;
    case 'rejected':
      return AppColors.error;
    default:
      return AppColors.warning;
  }
}

Future<void> showPassengerManifestSheet({
  required BuildContext context,
  required DioClient client,
  required BusScheduleModel schedule,
  required AppStrings s,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) {
          return FutureBuilder(
            future: client.dio.get('/management/driver/trips/${schedule.id}/manifest'),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(client.parseError(snapshot.error!).message),
                  ),
                );
              }
              final raw = snapshot.data?.data['data']['passengers'] as List<dynamic>? ?? [];
              final passengers = raw
                  .map((e) => ManifestPassengerModel.fromJson(e as Map<String, dynamic>))
                  .toList();

              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.groups_rounded, color: AppColors.royalBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.viewManifest} (${passengers.length})',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                              ),
                              Text(
                                '${s.cityName(schedule.route.originCity)} → ${s.cityName(schedule.route.destinationCity)} • ${schedule.bus.registrationNumber}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: passengers.isEmpty
                        ? Center(child: Text(s.t('ابھی کوئی مسافر بک نہیں ہوا', 'No passengers booked yet')))
                        : ListView.separated(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.all(16),
                            itemCount: passengers.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final p = passengers[i];
                              final isPaid = p.paymentStatus == 'paid';
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.primaryNavy,
                                    foregroundColor: AppColors.goldenAccent,
                                    child: Text(
                                      p.seatNumber,
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                                    ),
                                  ),
                                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text('${p.phone} • ${p.bookingCode}'),
                                  trailing: StatusPill(
                                    label: s.paymentStatus(p.paymentStatus),
                                    color: isPaid ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

String formatPkrUrdu(int amount, AppStrings s) {
  return '${AppFormatters.pkr(amount).replaceAll('PKR ', '')} ${s.pkr}';
}

class ManagementFilterBar extends StatefulWidget {
  final ManagementFilter filter;
  final AppStrings s;
  final ValueChanged<ManagementFilter> onChanged;
  final List<(String value, String label)>? statusOptions;

  const ManagementFilterBar({
    super.key,
    required this.filter,
    required this.s,
    required this.onChanged,
    this.statusOptions,
  });

  @override
  State<ManagementFilterBar> createState() => _ManagementFilterBarState();
}

class _ManagementFilterBarState extends State<ManagementFilterBar> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.filter.search);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final f = widget.filter;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (val) => widget.onChanged(f.copyWith(search: val)),
            onChanged: (val) {
              if (val.isEmpty && f.search.isNotEmpty) {
                widget.onChanged(f.copyWith(search: ''));
              }
            },
            decoration: InputDecoration(
              hintText: s.searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchCtrl.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        widget.onChanged(f.copyWith(search: ''));
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    onPressed: () => widget.onChanged(f.copyWith(search: _searchCtrl.text)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in [
                  ('all', s.allFilter),
                  ('today', s.todayFilter),
                  ('week', s.weekFilter),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: f.dateFilter == item.$1,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: f.dateFilter == item.$1 ? Colors.white : null,
                      ),
                      onSelected: (_) => widget.onChanged(f.copyWith(dateFilter: item.$1)),
                    ),
                  ),
                if (widget.statusOptions != null)
                  for (final opt in widget.statusOptions!)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(opt.$2),
                        selected: f.statusFilter == opt.$1,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: f.statusFilter == opt.$1 ? Colors.white : null,
                        ),
                        onSelected: (_) => widget.onChanged(f.copyWith(statusFilter: opt.$1)),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
