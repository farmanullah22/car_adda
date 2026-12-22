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

class DriverExpensesScreen extends ConsumerWidget {
  const DriverExpensesScreen({super.key});

  Future<void> _showAddExpenseDialog(
    BuildContext context,
    WidgetRef ref,
    List<BusScheduleModel> trips,
  ) async {
    final s = ref.read(stringsProvider);
    String category = 'fuel';
    String? scheduleId = trips.isNotEmpty ? trips.first.id : null;
    final vehicleCtrl = TextEditingController(
      text: trips.isNotEmpty ? trips.first.bus.registrationNumber : '',
    );
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('نیا خرچ درج کریں', 'Log Trip Expense')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (trips.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: scheduleId,
                    decoration: InputDecoration(labelText: s.t('متعلقہ ٹرپ', 'Trip')),
                    items: trips
                        .map((t) => DropdownMenuItem(
                              value: t.id,
                              child: Text('${s.cityName(t.route.originCity)} → ${s.cityName(t.route.destinationCity)}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      setS(() {
                        scheduleId = v;
                        final match = trips.where((t) => t.id == v).firstOrNull;
                        if (match != null) vehicleCtrl.text = match.bus.registrationNumber;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: InputDecoration(labelText: s.t('خرچ کی قسم', 'Category')),
                  items: ['fuel', 'toll', 'maintenance', 'food', 'other']
                      .map((c) => DropdownMenuItem(value: c, child: Text(s.expenseCategory(c))))
                      .toList(),
                  onChanged: (v) => setS(() => category = v ?? 'fuel'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: vehicleCtrl,
                  decoration: InputDecoration(labelText: s.t('گاڑی نمبر', 'Vehicle #')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('رقم (روپے)', 'Amount (PKR)')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: InputDecoration(labelText: s.t('تفصیل / نوٹ', 'Notes')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(managementExpensesProvider.notifier).createExpense({
                    'scheduleId': scheduleId,
                    'vehicleLabel': vehicleCtrl.text,
                    'category': category,
                    'amountPkr': int.tryParse(amountCtrl.text) ?? 0,
                    'notes': notesCtrl.text,
                  });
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
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final filter = ref.watch(expenseFilterProvider);
    final expensesAsync = ref.watch(managementExpensesProvider);
    final trips = ref.watch(driverTripsProvider).valueOrNull ?? <BusScheduleModel>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('سفر کے اخراجات', 'Trip Expenses')),
        actions: [
          IconButton(
            onPressed: () => ref.read(managementExpensesProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'driver_expenses_fab',
        onPressed: () => _showAddExpenseDialog(context, ref, trips),
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: AppColors.goldenAccent,
        icon: const Icon(Icons.add_rounded),
        label: Text(s.t('خرچ درج کریں', 'Add Expense')),
      ),
      body: Column(
        children: [
          ResponsiveCenter(
            maxWidth: 900,
            child: ManagementFilterBar(
              filter: filter,
              s: s,
              onChanged: (next) => ref.read(expenseFilterProvider.notifier).state = next,
              statusOptions: [
                ('all', s.allFilter),
                ('pending', s.expenseStatus('pending')),
                ('approved', s.expenseStatus('approved')),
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
              data: (expenses) => RefreshIndicator(
                onRefresh: () => ref.read(managementExpensesProvider.notifier).refresh(),
                child: ResponsiveCenter(
                  maxWidth: 900,
                  child: expenses.isEmpty
                      ? EmptyStateView(
                          icon: Icons.receipt_long_outlined,
                          title: s.noData,
                          subtitle: s.t('ابھی کوئی خرچ درج نہیں کیا گیا', 'No trip expenses logged yet'),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                          itemCount: expenses.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final exp = expenses[i];
                            return AnimatedEntrance(
                              index: i,
                              child: AppInteractiveCard(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: expenseStatusColor(exp.status).withValues(alpha: 0.14),
                                    child: Icon(Icons.receipt_long_rounded, color: expenseStatusColor(exp.status)),
                                  ),
                                  title: Text(
                                    '${s.expenseCategory(exp.category)} — ${formatPkrUrdu(exp.amountPkr, s)}',
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  subtitle: Text(
                                    '${exp.vehicleLabel} • ${AppFormatters.dateTime(exp.createdAt)}'
                                    '${exp.notes.isNotEmpty ? '\n${exp.notes}' : ''}',
                                  ),
                                  isThreeLine: exp.notes.isNotEmpty,
                                  trailing: StatusPill(
                                    label: s.expenseStatus(exp.status),
                                    color: expenseStatusColor(exp.status),
                                  ),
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
    );
  }
}
