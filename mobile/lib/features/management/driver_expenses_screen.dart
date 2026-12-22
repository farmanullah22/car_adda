import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_widgets.dart';

class DriverExpensesScreen extends ConsumerStatefulWidget {
  const DriverExpensesScreen({super.key});

  @override
  ConsumerState<DriverExpensesScreen> createState() => _DriverExpensesScreenState();
}

class _DriverExpensesScreenState extends ConsumerState<DriverExpensesScreen> {
  bool _loading = true;
  String? _error;
  List<TripExpenseModel> _expenses = [];
  List<BusScheduleModel> _trips = [];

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
      final results = await Future.wait([
        client.dio.get('/management/expenses'),
        client.dio.get('/management/driver/trips'),
      ]);
      if (!mounted) return;
      final expList = results[0].data['data']['expenses'] as List<dynamic>? ?? [];
      final tripList = results[1].data['data']['trips'] as List<dynamic>? ?? [];
      setState(() {
        _expenses = expList.map((e) => TripExpenseModel.fromJson(e as Map<String, dynamic>)).toList();
        _trips = tripList.map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>)).toList();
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

  Future<void> _showAddExpenseDialog() async {
    final s = ref.read(stringsProvider);
    String category = 'fuel';
    String? scheduleId = _trips.isNotEmpty ? _trips.first.id : null;
    final vehicleCtrl = TextEditingController(
      text: _trips.isNotEmpty ? _trips.first.bus.registrationNumber : '',
    );
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(s.t('نیا خرچ درج کریں', 'Log Trip Expense')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_trips.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: scheduleId,
                    decoration: InputDecoration(labelText: s.t('متعلقہ ٹرپ', 'Trip')),
                    items: _trips
                        .map((t) => DropdownMenuItem(
                              value: t.id,
                              child: Text('${s.cityName(t.route.originCity)} → ${s.cityName(t.route.destinationCity)}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      setS(() {
                        scheduleId = v;
                        final match = _trips.where((t) => t.id == v).firstOrNull;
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
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
            ElevatedButton(
              onPressed: () async {
                final client = ref.read(dioClientProvider);
                try {
                  await client.dio.post('/management/expenses', data: {
                    'scheduleId': scheduleId,
                    'vehicleLabel': vehicleCtrl.text,
                    'category': category,
                    'amountPkr': int.tryParse(amountCtrl.text) ?? 0,
                    'notes': notesCtrl.text,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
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
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('سفر کے اخراجات', 'Trip Expenses')),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'driver_expenses_fab',
        onPressed: _showAddExpenseDialog,
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: AppColors.goldenAccent,
        icon: const Icon(Icons.add_rounded),
        label: Text(s.t('خرچ درج کریں', 'Add Expense')),
      ),
      body: _loading
          ? const ManagementLoadingView(maxWidth: 900, count: 4)
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ResponsiveCenter(
                    maxWidth: 900,
                    child: _expenses.isEmpty
                        ? EmptyStateView(
                            icon: Icons.receipt_long_outlined,
                            title: s.noData,
                            subtitle: s.t('ابھی کوئی خرچ درج نہیں کیا گیا', 'No trip expenses logged yet'),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                            itemCount: _expenses.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final exp = _expenses[i];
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
    );
  }
}
