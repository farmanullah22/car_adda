import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<NotificationModel> _items = [];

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
      final res = await client.dio.get('/notifications');
      final list = (res.data['data']['notifications'] as List<dynamic>? ?? [])
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _items = list;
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

  Future<void> _markAllRead() async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.put('/notifications/read-all');
      _load();
    } catch (_) {}
  }

  Future<void> _markRead(String id) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.put('/notifications/$id/read');
      _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('اطلاعات', 'Notifications')),
        actions: [
          TextButton(
            onPressed: _markAllRead,
            child: Text(s.t('سب پڑھے ہوئے نشان زد کریں', 'Mark All Read')),
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 840,
        child: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: ShimmerCardList(count: 4))
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? EmptyStateView(
                      icon: Icons.notifications_none_rounded,
                      title: s.t('کوئی نئی اطلاع نہیں', 'All caught up'),
                      subtitle: s.t(
                        'بکنگ اور ٹرپ اپڈیٹس یہاں نظر آئیں گی۔',
                        'Booking updates and trip alerts will appear here.',
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final n = _items[idx];
                          return Card(
                            child: ListTile(
                              onTap: n.isRead ? null : () => _markRead(n.id),
                              leading: CircleAvatar(
                                backgroundColor: (n.isRead
                                        ? AppColors.textSecondary
                                        : AppColors.royalBlue)
                                    .withValues(alpha: 0.14),
                                child: Icon(
                                  n.category == 'promo'
                                      ? Icons.local_offer_rounded
                                      : Icons.confirmation_number_rounded,
                                  color: n.isRead ? AppColors.textSecondary : AppColors.royalBlue,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n.title,
                                      style: TextStyle(
                                        fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (!n.isRead)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: AppColors.royalBlue,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${n.message}\n${AppFormatters.dateShort(n.createdAt)}',
                                  style: const TextStyle(fontSize: 12),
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
