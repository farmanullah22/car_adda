import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import 'management_widgets.dart';

class ManagerHisabScreen extends ConsumerStatefulWidget {
  const ManagerHisabScreen({super.key});

  @override
  ConsumerState<ManagerHisabScreen> createState() => _ManagerHisabScreenState();
}

class _ManagerHisabScreenState extends ConsumerState<ManagerHisabScreen> {
  bool _loading = true;
  String? _error;
  List<TripExpenseModel> _expenses = [];
  List<BusBookingModel> _bookings = [];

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
        client.dio.get('/management/bookings'),
      ]);
      if (!mounted) return;
      final expList = results[0].data['data']['expenses'] as List<dynamic>? ?? [];
      final bookList = results[1].data['data']['busBookings'] as List<dynamic>? ?? [];
      setState(() {
        _expenses = expList.map((e) => TripExpenseModel.fromJson(e as Map<String, dynamic>)).toList();
        _bookings = bookList.map((e) => BusBookingModel.fromJson(e as Map<String, dynamic>)).toList();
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

  Future<void> _updateExpense(String id, String status) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.patch('/management/expenses/$id/status', data: {'status': status});
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _settleBooking(String id) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.put('/management/bookings/$id/settle', data: {'type': 'bus'});
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.navHisab),
          actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
          bottom: TabBar(
            tabs: [
              Tab(text: s.t('ڈرائیور اخراجات', 'Driver Expenses')),
              Tab(text: s.t('کاؤنٹر بکنگز', 'Counter Bookings')),
            ],
          ),
        ),
        body: _loading
            ? const ManagementLoadingView(maxWidth: 900, count: 4)
            : _error != null
                ? ErrorStateView(message: _error!, onRetry: _load)
                : TabBarView(
                    children: [
                      RefreshIndicator(
                        onRefresh: _load,
                        child: ResponsiveCenter(
                          maxWidth: 900,
                          child: _expenses.isEmpty
                              ? Center(child: Text(s.noData))
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _expenses.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (_, i) {
                                    final exp = _expenses[i];
                                    return Card(
                                      child: Padding(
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
                                              Text(exp.notes, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                            if (exp.status == 'pending') ...[
                                              const SizedBox(height: 10),
                                              Row(
                                                children: [
                                                  ElevatedButton.icon(
                                                    onPressed: () => _updateExpense(exp.id, 'approved'),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: AppColors.success,
                                                      minimumSize: const Size(110, 38),
                                                    ),
                                                    icon: const Icon(Icons.check_rounded, size: 16),
                                                    label: Text(s.approve),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  OutlinedButton.icon(
                                                    onPressed: () => _updateExpense(exp.id, 'rejected'),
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
                      RefreshIndicator(
                        onRefresh: _load,
                        child: ResponsiveCenter(
                          maxWidth: 900,
                          child: _bookings.isEmpty
                              ? Center(child: Text(s.noData))
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _bookings.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (_, i) {
                                    final b = _bookings[i];
                                    final isPaid = b.paymentStatus == 'paid';
                                    return Card(
                                      child: ListTile(
                                        title: Text(
                                          '${b.bookingCode} • ${formatPkrUrdu(b.totalPkr, s)}',
                                          style: const TextStyle(fontWeight: FontWeight.w800),
                                        ),
                                        subtitle: Text(
                                          '${b.contactName} (${b.seatNumbers.join(', ')})\n'
                                          '${s.cityName(b.schedule?.route.originCity ?? '')} → ${s.cityName(b.schedule?.route.destinationCity ?? '')} • ${AppFormatters.dateTime(b.createdAt)}',
                                        ),
                                        isThreeLine: true,
                                        trailing: isPaid
                                            ? StatusPill(label: s.paymentStatus(b.paymentStatus), color: AppColors.success)
                                            : ElevatedButton(
                                                onPressed: () => _settleBooking(b.id),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.royalBlue,
                                                  minimumSize: const Size(90, 36),
                                                ),
                                                child: Text(s.settleCash, style: const TextStyle(fontSize: 12)),
                                              ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
