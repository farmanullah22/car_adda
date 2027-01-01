import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_providers.dart';
import 'management_widgets.dart';

class ManagerHisabScreen extends ConsumerWidget {
  const ManagerHisabScreen({super.key});

  Future<void> _showSubmitRoznamchaDialog(
    BuildContext context,
    WidgetRef ref,
    int defaultCash,
  ) async {
    final s = ref.read(stringsProvider);
    final cashCtrl = TextEditingController(text: '${defaultCash < 0 ? 0 : defaultCash}');
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.submitRoznamcha),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cashCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('دراز میں موجود نقد رقم (روپے)', 'Cash Counted (PKR)')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: InputDecoration(labelText: s.t('نوٹ / تفصیل', 'Notes')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(roznamchaProvider.notifier).submitClosing(
                      cashCountedPkr: int.tryParse(cashCtrl.text) ?? 0,
                      notes: notesCtrl.text,
                    );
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
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final expFilter = ref.watch(expenseFilterProvider);
    final bookFilter = ref.watch(bookingFilterProvider);

    final expensesAsync = ref.watch(managementExpensesProvider);
    final bookingsAsync = ref.watch(managementBookingsProvider);
    final roznamchaAsync = ref.watch(roznamchaProvider);
    final settlementsAsync = ref.watch(settlementsProvider);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.navHisab),
          actions: [
            IconButton(
              onPressed: () {
                ref.read(managementExpensesProvider.notifier).refresh();
                ref.read(managementBookingsProvider.notifier).refresh();
                ref.read(roznamchaProvider.notifier).refresh();
                ref.read(settlementsProvider.notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: s.t('ڈرائیور اخراجات', 'Driver Expenses')),
              Tab(text: s.t('کاؤنٹر بکنگز', 'Counter Bookings')),
              Tab(text: s.roznamcha),
              Tab(text: s.tripSettlement),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Driver Expenses
            Column(
              children: [
                ResponsiveCenter(
                  maxWidth: 900,
                  child: ManagementFilterBar(
                    filter: expFilter,
                    s: s,
                    onChanged: (next) => ref.read(expenseFilterProvider.notifier).state = next,
                    statusOptions: [
                      ('all', s.allFilter),
                      ('pending', s.expenseStatus('pending')),
                      ('approved', s.expenseStatus('approved')),
                      ('rejected', s.expenseStatus('rejected')),
                    ],
                  ),
                ),
                Expanded(
                  child: expensesAsync.when(
                    loading: () => const ManagementLoadingView(maxWidth: 900, count: 4),
                    error: (err, _) => ErrorStateView(
                      message: ref.read(dioClientProvider).parseError(err).message,
                      onRetry: () => ref.read(managementExpensesProvider.notifier).refresh(),
                    ),
                    data: (expenses) => expenses.isEmpty
                        ? EmptyStateView(
                            icon: Icons.receipt_long_outlined,
                            title: s.noData,
                            subtitle: s.t('کوئی خرچ نہیں ملا', 'No expenses match your filter'),
                          )
                        : RefreshIndicator(
                            onRefresh: () => ref.read(managementExpensesProvider.notifier).refresh(),
                            child: ResponsiveCenter(
                              maxWidth: 900,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: expenses.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final exp = expenses[i];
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
                                              Text(
                                                '${s.expenseCategory(exp.category)} • ${formatPkrUrdu(exp.amountPkr, s)}',
                                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                              ),
                                              StatusPill(
                                                label: s.expenseStatus(exp.status),
                                                color: expenseStatusColor(exp.status),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text('${exp.driverName} (${exp.vehicleLabel})'),
                                          if (exp.notes.isNotEmpty)
                                            Text(exp.notes,
                                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                          if (exp.status == 'pending') ...[
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                ElevatedButton.icon(
                                                  onPressed: () => ref
                                                      .read(managementExpensesProvider.notifier)
                                                      .updateStatus(exp.id, 'approved'),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppColors.success,
                                                    minimumSize: const Size(110, 38),
                                                  ),
                                                  icon: const Icon(Icons.check_rounded, size: 16),
                                                  label: Text(s.approve),
                                                ),
                                                const SizedBox(width: 10),
                                                OutlinedButton.icon(
                                                  onPressed: () => ref
                                                      .read(managementExpensesProvider.notifier)
                                                      .updateStatus(exp.id, 'rejected'),
                                                  style: OutlinedButton.styleFrom(minimumSize: const Size(110, 38)),
                                                  icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                                                  label: Text(s.reject, style: const TextStyle(color: AppColors.error)),
                                                ),
                                              ],
                                            ),
                                          ],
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

            // Tab 2: Counter Bookings
            Column(
              children: [
                ResponsiveCenter(
                  maxWidth: 900,
                  child: ManagementFilterBar(
                    filter: bookFilter,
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
                    loading: () => const ManagementLoadingView(maxWidth: 900, count: 4),
                    error: (err, _) => ErrorStateView(
                      message: ref.read(dioClientProvider).parseError(err).message,
                      onRetry: () => ref.read(managementBookingsProvider.notifier).refresh(),
                    ),
                    data: (data) => (data.busBookings.isEmpty && data.carBookings.isEmpty)
                        ? EmptyStateView(
                            icon: Icons.confirmation_number_outlined,
                            title: s.noData,
                            subtitle: s.t('کوئی بکنگ نہیں ملی', 'No counter bookings found'),
                          )
                        : RefreshIndicator(
                            onRefresh: () => ref.read(managementBookingsProvider.notifier).refresh(),
                            child: ResponsiveCenter(
                              maxWidth: 900,
                              child: ListView(
                                padding: const EdgeInsets.all(16),
                                children: [
                                  ...data.busBookings.map((b) {
                                    final isPaid = b.paymentStatus == 'paid';
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: AppInteractiveCard(
                                        child: ListTile(
                                          title: Text(
                                            '${b.bookingCode} • ${formatPkrUrdu(b.totalPkr, s)}',
                                            style: const TextStyle(fontWeight: FontWeight.w700),
                                          ),
                                          subtitle: Text(
                                            '${b.contactName} (${b.seatNumbers.join(', ')})\n'
                                            '${s.cityName(b.schedule?.route.originCity ?? '')} → ${s.cityName(b.schedule?.route.destinationCity ?? '')} • ${AppFormatters.dateTime(b.createdAt)}',
                                          ),
                                          isThreeLine: true,
                                          trailing: isPaid
                                              ? StatusPill(label: s.paymentStatus(b.paymentStatus), color: AppColors.success)
                                              : ElevatedButton(
                                                  onPressed: () => ref
                                                      .read(managementBookingsProvider.notifier)
                                                      .settleBooking(b.id, 'bus'),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppColors.royalBlue,
                                                    minimumSize: const Size(90, 36),
                                                  ),
                                                  child: Text(s.settleCash, style: const TextStyle(fontSize: 12)),
                                                ),
                                        ),
                                      ),
                                    );
                                  }),
                                  ...data.carBookings.map((c) {
                                    final isPaid = c.paymentStatus == 'paid';
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: AppInteractiveCard(
                                        child: ListTile(
                                          leading: const Icon(Icons.directions_car_rounded, color: AppColors.emeraldPrimary),
                                          title: Text(
                                            '${c.bookingCode} • ${formatPkrUrdu(c.totalPkr, s)}',
                                            style: const TextStyle(fontWeight: FontWeight.w700),
                                          ),
                                          subtitle: Text('${c.car?.name ?? 'Car'}\n${c.pickupLocation} → ${c.destination}'),
                                          isThreeLine: true,
                                          trailing: isPaid
                                              ? StatusPill(label: s.paymentStatus(c.paymentStatus), color: AppColors.success)
                                              : ElevatedButton(
                                                  onPressed: () => ref
                                                      .read(managementBookingsProvider.notifier)
                                                      .settleBooking(c.id, 'car'),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppColors.emeraldPrimary,
                                                    minimumSize: const Size(90, 36),
                                                  ),
                                                  child: Text(s.settleCash, style: const TextStyle(fontSize: 12)),
                                                ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),

            // Tab 3: Roznamcha (Daily Closing)
            roznamchaAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 900, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(roznamchaProvider.notifier).refresh(),
              ),
              data: (roz) {
                final live = roz.liveSummary;
                return RefreshIndicator(
                  onRefresh: () => ref.read(roznamchaProvider.notifier).refresh(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: ResponsiveCenter(
                      maxWidth: 900,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: AppColors.navyHeroGradient,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${s.roznamcha} (${live.dateKey})',
                                  style: const TextStyle(
                                    color: AppColors.goldenAccent,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${s.t('خالص کیش ہینڈ اوور', 'Net Cash Handover')}: ${formatPkrUrdu(live.netCashHandoverPkr, s)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${s.t('کل وصولی', 'Collection')}: ${formatPkrUrdu(live.totalCollectionPkr, s)} • '
                                  '${s.t('منظور اخراجات', 'Approved Exp')}: ${formatPkrUrdu(live.approvedExpensesPkr, s)} • '
                                  '${s.t('اڈہ کمیشن', 'Commission')}: ${formatPkrUrdu(live.addaCommissionPkr, s)}',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _showSubmitRoznamchaDialog(context, ref, live.netCashHandoverPkr),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.goldenAccent,
                                    foregroundColor: AppColors.primaryNavy,
                                  ),
                                  icon: const Icon(Icons.fact_check_rounded),
                                  label: Text(s.submitRoznamcha),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          SectionHeader(title: s.t('جمع شدہ روزنامچے', 'Submitted Closings')),
                          const SizedBox(height: 10),
                          if (roz.closings.isEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Center(child: Text(s.noData)),
                              ),
                            )
                          else
                            ...roz.closings.map((c) {
                              final verified = c.status == 'verified';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: AppInteractiveCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${c.dateKey} • ${formatPkrUrdu(c.cashCountedPkr, s)}',
                                            style: const TextStyle(fontWeight: FontWeight.w900),
                                          ),
                                          StatusPill(
                                            label: verified
                                                ? s.t('تصدیق شدہ', 'Verified')
                                                : s.t('زیرِ تصدیق', 'Submitted'),
                                            color: verified ? AppColors.success : AppColors.warning,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${s.t('جمع کنندہ', 'By')}: ${c.closedByName} • '
                                        '${s.t('فرق', 'Variance')}: ${formatPkrUrdu(c.variancePkr, s)}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                      if (c.notes.isNotEmpty) Text(c.notes, style: const TextStyle(fontSize: 12)),
                                      if (!verified) ...[
                                        const SizedBox(height: 8),
                                        ElevatedButton.icon(
                                          onPressed: () =>
                                              ref.read(roznamchaProvider.notifier).verifyClosing(c.id),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.success,
                                            minimumSize: const Size(120, 36),
                                          ),
                                          icon: const Icon(Icons.verified_rounded, size: 16),
                                          label: Text(s.verifyRoznamcha),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Tab 4: Driver Trip Settlement
            settlementsAsync.when(
              loading: () => const ManagementLoadingView(maxWidth: 900, count: 4),
              error: (err, _) => ErrorStateView(
                message: ref.read(dioClientProvider).parseError(err).message,
                onRetry: () => ref.read(settlementsProvider.notifier).refresh(),
              ),
              data: (settlements) => RefreshIndicator(
                onRefresh: () => ref.read(settlementsProvider.notifier).refresh(),
                child: ResponsiveCenter(
                  maxWidth: 900,
                  child: settlements.isEmpty
                      ? Center(child: Text(s.noData))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: settlements.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final st = settlements[i];
                            final isSettled = st.status == 'settled';
                            return AppInteractiveCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '#${st.queueNumber} • ${s.cityName(st.originCity)} → ${s.cityName(st.destinationCity)}',
                                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                        ),
                                      ),
                                      StatusPill(
                                        label: isSettled
                                            ? s.settled
                                            : s.t('حساب باقی', 'Pending'),
                                        color: isSettled ? AppColors.success : AppColors.warning,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text('${st.driverName} • ${st.busName} (${st.busReg})'),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${s.t('کل کرایہ', 'Gross')}: ${formatPkrUrdu(st.grossFarePkr, s)} − '
                                    '${s.t('کمیشن', 'Comm')}: ${formatPkrUrdu(st.addaCommissionPkr, s)} − '
                                    '${s.t('اخراجات', 'Exp')}: ${formatPkrUrdu(st.driverExpensesPkr, s)}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${s.t('ڈرائیور ادائیگی', 'Driver Payout')}: ${formatPkrUrdu(st.netDriverPayoutPkr, s)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.royalBlue,
                                        ),
                                      ),
                                      if (!isSettled)
                                        ElevatedButton(
                                          onPressed: () => ref
                                              .read(settlementsProvider.notifier)
                                              .settleTrip(st.scheduleId),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primaryNavy,
                                            minimumSize: const Size(110, 36),
                                          ),
                                          child: Text(s.settleTrip, style: const TextStyle(fontSize: 12)),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
