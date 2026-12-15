import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  static const _tabs = ['upcoming', 'completed', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) _loadBookings();
    });
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final tab = _tabs[_tabController.index];
      final res = await client.dio.get('/bookings', queryParameters: {'tab': tab});
      final data = res.data['data'] as Map<String, dynamic>;
      final buses = (data['busBookings'] as List<dynamic>? ?? [])
          .map((b) => {'kind': 'bus', 'raw': Map<String, dynamic>.from(b as Map)});
      final cars = (data['carBookings'] as List<dynamic>? ?? [])
          .map((c) => {'kind': 'car', 'raw': Map<String, dynamic>.from(c as Map)});

      final combined = [...buses, ...cars];
      combined.sort((a, b) {
        final da = DateTime.tryParse((a['raw'] as Map)['createdAt']?.toString() ?? '') ?? DateTime.now();
        final db = DateTime.tryParse((b['raw'] as Map)['createdAt']?.toString() ?? '') ?? DateTime.now();
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        _items = combined;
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

  Future<void> _cancelBooking(String kind, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: const Text(
          'Your seats or vehicle will be released according to the cancellation policy.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Keep')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(100, 40),
            ),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final client = ref.read(dioClientProvider);
    try {
      final endpoint = kind == 'bus' ? '/bookings/$id/cancel' : '/bookings/car/$id/cancel';
      await client.dio.put(endpoint, data: {'reason': 'Cancelled from mobile app'});
      _loadBookings();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apiBase = ref.watch(apiBaseUrlProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: ResponsiveCenter(
        maxWidth: 920,
        child: _loading
            ? const Padding(padding: EdgeInsets.all(16), child: ShimmerCardList(count: 3))
            : _error != null
                ? ErrorStateView(message: _error!, onRetry: _loadBookings)
                : _items.isEmpty
                    ? EmptyStateView(
                        icon: Icons.confirmation_number_outlined,
                        title: 'No ${_tabs[_tabController.index]} bookings',
                        subtitle: 'Your bus tickets and car rentals will appear here.',
                      )
                    : RefreshIndicator(
                        onRefresh: _loadBookings,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (context, idx) {
                            final item = _items[idx];
                            final kind = item['kind'] as String;
                            final raw = item['raw'] as Map<String, dynamic>;
                            final isBus = kind == 'bus';
                            final code = raw['bookingCode']?.toString() ?? '';
                            final status = raw['status']?.toString() ?? '';
                            final payStatus = raw['paymentStatus']?.toString() ?? '';
                            final totalPkr = (raw['totalPkr'] as num?)?.toInt() ?? 0;

                            String title = '';
                            String subtitle = '';
                            String imageRef = '';

                            if (isBus) {
                              final sched = raw['schedule'] as Map<String, dynamic>?;
                              final route = sched?['route'] as Map<String, dynamic>?;
                              final bus = sched?['bus'] as Map<String, dynamic>?;
                              title =
                                  '${route?['originCity'] ?? ''} → ${route?['destinationCity'] ?? ''}';
                              subtitle =
                                  '${bus?['name'] ?? 'Bus'} • Seats ${(raw['seatNumbers'] as List<dynamic>? ?? []).join(', ')}';
                              imageRef = bus?['primaryImage']?.toString() ?? 'asset:luxury_coach';
                            } else {
                              final car = raw['car'] as Map<String, dynamic>?;
                              title = car?['name']?.toString() ?? 'Car Rental';
                              subtitle =
                                  '${raw['pickupLocation'] ?? ''} → ${raw['destination'] ?? ''}';
                              imageRef = car?['primaryImage']?.toString() ?? 'asset:sedan_car';
                            }

                            final canCancel = status == 'confirmed' || status == 'pending_payment';

                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        AppVehicleImage(
                                          imageRef: imageRef,
                                          apiBaseUrl: apiBase,
                                          width: 72,
                                          height: 72,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      code,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: AppColors.royalBlue,
                                                        fontWeight: FontWeight.w800,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  _StatusChip(status: status),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                subtitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${AppFormatters.pkr(totalPkr)} • ${payStatus.replaceAll('_', ' ')}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 20),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => Navigator.of(context).pushNamed(
                                              AppRoutes.bookingConfirmation,
                                              arguments: {'bookingType': kind, 'booking': raw},
                                            ),
                                            child: const Text('View Ticket'),
                                          ),
                                        ),
                                        if (canCancel) ...[
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () =>
                                                  _cancelBooking(kind, raw['_id'].toString()),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: AppColors.error,
                                              ),
                                              child: const Text('Cancel'),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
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

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color = AppColors.info;
    if (status == 'confirmed' || status == 'completed') color = AppColors.success;
    if (status == 'cancelled' || status == 'expired') color = AppColors.error;
    if (status == 'pending_payment') color = AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
      ),
    );
  }
}
