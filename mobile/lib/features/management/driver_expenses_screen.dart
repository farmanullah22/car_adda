import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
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

  static const _categories = ['fuel', 'food', 'toll', 'maintenance', 'repair', 'parking', 'other'];

  Future<void> _showExpenseDialog(
    BuildContext context,
    WidgetRef ref,
    List<BusScheduleModel> trips, {
    TripExpenseModel? existing,
  }) async {
    final s = ref.read(stringsProvider);
    final formKey = GlobalKey<FormState>();
    String category = existing?.category ?? 'fuel';
    String? scheduleId = trips.isNotEmpty ? trips.first.id : null;
    final vehicleCtrl = TextEditingController(
      text: existing?.vehicleLabel ?? (trips.isNotEmpty ? trips.first.bus.registrationNumber : (ref.read(authProvider).user?.assignedVehicle ?? '')),
    );
    final amountCtrl = TextEditingController(text: existing != null ? '${existing.amountPkr}' : '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    DateTime selectedDate = existing?.expenseDate ?? DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    XFile? receiptFile;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing != null ? s.t('خرچ میں ترمیم کریں', 'Edit Pending Expense') : s.t('نیا خرچ درج کریں', 'Log Trip Expense')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null && trips.isNotEmpty) ...[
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
                    initialValue: _categories.contains(category) ? category : 'fuel',
                    decoration: InputDecoration(labelText: '${s.t('خرچ کی قسم', 'Category')} *'),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(s.expenseCategory(c))))
                        .toList(),
                    onChanged: (v) => setS(() => category = v ?? 'fuel'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: vehicleCtrl,
                    decoration: InputDecoration(labelText: s.t('گاڑی نمبر', 'Vehicle #')),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: '${s.t('رقم (روپے)', 'Amount (PKR)')} *', hintText: 'e.g. 2500'),
                    validator: (val) {
                      final n = int.tryParse((val ?? '').trim());
                      if (n == null || n <= 0) {
                        return s.t('رقم 0 سے زیادہ ہونی چاہیے', 'Amount must be greater than zero');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate,
                              firstDate: DateTime.now().subtract(const Duration(days: 60)),
                              lastDate: DateTime.now().add(const Duration(days: 1)),
                            );
                            if (picked != null) setS(() => selectedDate = picked);
                          },
                          icon: const Icon(Icons.calendar_today_rounded, size: 15),
                          label: Text(AppFormatters.dateCompact(selectedDate), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(context: ctx, initialTime: selectedTime);
                            if (picked != null) setS(() => selectedTime = picked);
                          },
                          icon: const Icon(Icons.schedule_rounded, size: 15),
                          label: Text(selectedTime.format(ctx), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: s.t('تفصیل / نوٹ', 'Description / Notes')),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200);
                      if (picked != null) setS(() => receiptFile = picked);
                    },
                    icon: const Icon(Icons.receipt_rounded, size: 17),
                    label: Text(receiptFile != null ? receiptFile!.name : s.t('بل / رسید تصویر (اختیاری)', 'Receipt Photo (Optional)')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final payload = {
                  if (existing == null) 'scheduleId': scheduleId,
                  'vehicleLabel': vehicleCtrl.text.trim(),
                  'category': category,
                  'amountPkr': int.parse(amountCtrl.text.trim()),
                  'expenseDate': selectedDate.toIso8601String(),
                  'expenseTime': selectedTime.format(ctx),
                  'notes': notesCtrl.text.trim(),
                };
                try {
                  if (existing != null) {
                    await ref.read(managementExpensesProvider.notifier).editExpense(existing.id, payload, receiptFile: receiptFile);
                  } else {
                    await ref.read(managementExpensesProvider.notifier).createExpense(payload, receiptFile: receiptFile);
                  }
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.t('خرچ کامیابی سے محفوظ ہو گیا', 'Expense saved')),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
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

    final all = expensesAsync.valueOrNull ?? const <TripExpenseModel>[];
    final todayKey = AppFormatters.isoDate(DateTime.now());
    final monthKey = todayKey.substring(0, 7);
    final todaySum = all
        .where((e) => AppFormatters.isoDate(e.expenseDate) == todayKey)
        .fold<int>(0, (sum, e) => sum + e.amountPkr);
    final monthSum = all
        .where((e) => AppFormatters.isoDate(e.expenseDate).startsWith(monthKey))
        .fold<int>(0, (sum, e) => sum + e.amountPkr);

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
        onPressed: () => _showExpenseDialog(context, ref, trips),
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: AppColors.goldenAccent,
        icon: const Icon(Icons.add_rounded),
        label: Text(s.t('خرچ درج کریں', 'Add Expense')),
      ),
      body: Column(
        children: [
          ResponsiveCenter(
            maxWidth: 900,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: ManagementKpiCard(
                      title: s.t('آج کے اخراجات', "Today's Expenses"),
                      value: formatPkrUrdu(todaySum, s),
                      icon: Icons.today_rounded,
                      color: AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ManagementKpiCard(
                      title: s.t('ماہانہ اخراجات', 'Monthly Expenses'),
                      value: formatPkrUrdu(monthSum, s),
                      icon: Icons.calendar_month_rounded,
                      color: AppColors.emeraldPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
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
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    '${exp.vehicleLabel} • ${AppFormatters.dateShort(exp.expenseDate)}${exp.expenseTime.isNotEmpty ? ' • ${exp.expenseTime}' : ''}'
                                    '${exp.notes.isNotEmpty ? '\n${exp.notes}' : ''}',
                                  ),
                                  isThreeLine: exp.notes.isNotEmpty,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (exp.status == 'pending')
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, size: 19),
                                          tooltip: s.t('ترمیم', 'Edit'),
                                          onPressed: () => _showExpenseDialog(context, ref, trips, existing: exp),
                                        ),
                                      StatusPill(
                                        label: s.expenseStatus(exp.status),
                                        color: expenseStatusColor(exp.status),
                                      ),
                                    ],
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
