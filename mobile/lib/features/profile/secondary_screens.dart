import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class TravelHistoryScreen extends ConsumerStatefulWidget {
  const TravelHistoryScreen({super.key});

  @override
  ConsumerState<TravelHistoryScreen> createState() => _TravelHistoryScreenState();
}

class _TravelHistoryScreenState extends ConsumerState<TravelHistoryScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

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
      final res = await client.dio.get('/bookings');
      final data = res.data['data'] as Map<String, dynamic>;
      final buses = (data['busBookings'] as List<dynamic>? ?? [])
          .map((e) => {'kind': 'Bus', 'raw': Map<String, dynamic>.from(e as Map)});
      final cars = (data['carBookings'] as List<dynamic>? ?? [])
          .map((e) => {'kind': 'Car', 'raw': Map<String, dynamic>.from(e as Map)});
      if (!mounted) return;
      setState(() {
        _items = [...buses, ...cars];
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
    return Scaffold(
      appBar: AppBar(title: const Text('Travel History')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: ShimmerCardList(count: 3))
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.history_rounded,
                      title: 'No journeys yet',
                      subtitle: 'All your past and current trips appear here.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final kind = _items[idx]['kind'] as String;
                        final raw = _items[idx]['raw'] as Map<String, dynamic>;
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              kind == 'Bus'
                                  ? Icons.directions_bus_rounded
                                  : Icons.directions_car_rounded,
                              color: AppColors.royalBlue,
                            ),
                            title: Text(raw['bookingCode']?.toString() ?? ''),
                            subtitle: Text('Status: ${raw['status']} • ${raw['paymentStatus']}'),
                            trailing: Text(
                              AppFormatters.pkr((raw['totalPkr'] as num?)?.toInt() ?? 0),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}

class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final methods = user?.savedPaymentMethods ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Methods')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ...methods.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_rounded, color: AppColors.royalBlue),
                  title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(m.maskedIdentifier),
                  trailing: m.isDefault
                      ? const Chip(label: Text('Default'))
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.royalBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Supported Settlement Channels in Pakistan: Cash on Terminal / Pickup, Easypaisa, JazzCash, and Visa/Mastercard (digital gateways require live merchant credentials).',
              style: TextStyle(fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: ref.read(apiBaseUrlProvider));
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final lang = ref.watch(languageProvider);
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.navSettings)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 680,
          child: Column(
            children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.languageLabel, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'ur', label: Text(s.urduLabel)),
                      ButtonSegment(value: 'en', label: Text(s.englishLabel)),
                    ],
                    selected: {lang},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        ref.read(languageProvider.notifier).setLanguage(set.first);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: Text(s.darkMode, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.t('ہلکی اور گہری تھیم تبدیل کریں', 'Switch between light and dark theme')),
              value: isDark,
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.backendUrlLabel,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 6),
                  Text(
                    'Default: ${ApiConstants.defaultBaseUrl}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: s.t('API بیس لنک', 'API Base URL'),
                      hintText: 'http://192.168.1.10:5000/api',
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppPrimaryButton(
                    label: s.save,
                    onPressed: () async {
                      await ref.read(apiBaseUrlProvider.notifier).updateUrl(_urlCtrl.text);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.t('API لنک محفوظ ہو گیا', 'API endpoint updated')),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (ref.watch(authProvider).status == AuthStatus.authenticated)
            OutlinedButton(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Deactivate Account?'),
                    content: const Text('Your account will be deactivated and signed out.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                      ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                        child: const Text('Deactivate'),
                      ),
                    ],
                  ),
                );
                if (confirm != true) return;
                final client = ref.read(dioClientProvider);
                await client.dio.delete('/users/account');
                await ref.read(authProvider.notifier).logout();
                if (!context.mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('Delete / Deactivate Account'),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

class StaticInfoScreen extends StatelessWidget {
  final String title;
  final String body;

  const StaticInfoScreen({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(body, style: const TextStyle(height: 1.6, fontSize: 14)),
            ),
          ),
        ),
      ),
    );
  }
}
