import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import '../management/management_providers.dart';
import '../management/management_widgets.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> args;

  const PaymentScreen({super.key, required this.args});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  String _selectedMethod = 'cash_counter';
  bool _submitting = false;

  Future<void> _submitBooking() async {
    setState(() => _submitting = true);
    final client = ref.read(dioClientProvider);
    final bookingType = widget.args['bookingType']?.toString() ?? 'bus';
    final payload = Map<String, dynamic>.from(widget.args['payload'] as Map);
    payload['paymentMethod'] = _selectedMethod;

    try {
      final endpoint = bookingType == 'bus' ? '/bookings/bus' : '/bookings/car';
      final res = await client.dio.post(endpoint, data: payload);
      final data = res.data['data'] as Map<String, dynamic>;
      ref.invalidate(managementSchedulesProvider);
      ref.invalidate(managementBookingsProvider);
      ref.invalidate(managerDashboardProvider);
      ref.invalidate(roznamchaProvider);
      ref.invalidate(settlementsProvider);
      ref.invalidate(driverTripsProvider);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.bookingConfirmation,
        (route) => route.settings.name == AppRoutes.mainShell || route.isFirst,
        arguments: {
          'bookingType': bookingType,
          'booking': data['booking'],
          'payment': data['payment'],
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(client.parseError(e).message), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final totalPkr = (widget.args['totalPkr'] as num?)?.toInt() ?? 0;
    final title = widget.args['summaryTitle']?.toString() ?? s.appName;
    final subtitle = widget.args['summarySubtitle']?.toString() ?? '';

    final methods = [
      (
        id: 'cash_counter',
        title: s.t('کاؤنٹر پر نقد رقم / پرچی', 'Cash at Adda Counter'),
        subtitle: s.t(
          'سیٹ فوری کنفرم ہو گی۔ منشی کاؤنٹر پر نقد رقم وصول کر کے پرچی جاری کرے گا۔',
          'Confirms seat immediately. Collect cash in PKR at Mardan Adda counter.',
        ),
        icon: Icons.payments_outlined,
      ),
      (
        id: 'easypaisa',
        title: s.t('ایزی پیسہ موبائل اکاؤنٹ', 'Easypaisa Mobile Wallet'),
        subtitle: s.t(
          '15 منٹ کے لیے سیٹ ہولڈ ہو گی جب تک گیٹ وے ادائیگی مکمل نہ ہو۔',
          'Creates a 15-min reservation hold awaiting Easypaisa confirmation.',
        ),
        icon: Icons.phone_android_rounded,
      ),
      (
        id: 'jazzcash',
        title: s.t('جاز کیش موبائل اکاؤنٹ', 'JazzCash Mobile Account'),
        subtitle: s.t(
          '15 منٹ کے لیے سیٹ ہولڈ ہو گی جب تک گیٹ وے ادائیگی مکمل نہ ہو۔',
          'Creates a 15-min reservation hold awaiting JazzCash confirmation.',
        ),
        icon: Icons.account_balance_wallet_outlined,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(s.paymentMethodTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.navyHeroGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.totalPayable, style: const TextStyle(color: Colors.white70)),
                        Text(
                          formatPkrUrdu(totalPkr, s),
                          style: const TextStyle(
                            color: AppColors.goldenAccent,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SectionHeader(title: s.paymentMethodTitle),
              const SizedBox(height: 10),
              ...methods.map((m) {
                final selected = _selectedMethod == m.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () => setState(() => _selectedMethod = m.id),
                    borderRadius: BorderRadius.circular(18),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? AppColors.royalBlue : AppColors.borderLight,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (selected ? AppColors.royalBlue : AppColors.textSecondary)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              m.icon,
                              color: selected ? AppColors.royalBlue : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                const SizedBox(height: 3),
                                Text(
                                  m.subtitle,
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selected ? AppColors.royalBlue : AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: _selectedMethod == 'cash_counter'
                    ? s.confirmCounterBooking
                    : s.t('ہولڈ بکنگ بنائیں', 'Create Payment Hold'),
                isLoading: _submitting,
                onPressed: _submitBooking,
                icon: Icons.verified_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
