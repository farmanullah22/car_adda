import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';
import '../management/management_widgets.dart';

class BusBookingSummaryScreen extends ConsumerWidget {
  final BusScheduleModel schedule;
  final List<BusSeatModel> seats;
  final List<Map<String, dynamic>> passengers;
  final String contactName;
  final String contactPhone;
  final String contactEmail;

  const BusBookingSummaryScreen({
    super.key,
    required this.schedule,
    required this.seats,
    required this.passengers,
    required this.contactName,
    required this.contactPhone,
    required this.contactEmail,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final subtotal = seats.fold<int>(0, (sum, seat) => sum + seat.pricePkr);
    final tax = (subtotal * schedule.taxRate).round();
    final serviceCharge = schedule.serviceChargePkr;
    final total = subtotal + tax + serviceCharge;

    return Scaffold(
      appBar: AppBar(title: Text(s.bookingSummaryTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.cityName(schedule.route.originCity)} → ${s.cityName(schedule.route.destinationCity)}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                      const SizedBox(height: 6),
                      Text('${schedule.bus.company?.name ?? ''} • ${schedule.bus.name}'),
                      const SizedBox(height: 6),
                      Text(
                        '${AppFormatters.dateShort(schedule.departureTime)} • ${AppFormatters.timeOnly(schedule.departureTime)}',
                        style: const TextStyle(color: AppColors.royalBlue, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${s.selected} ${s.seats}: ${seats.map((seat) => seat.seatNumber).join(', ')}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SectionHeader(title: s.passengersLabel),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: passengers
                      .map(
                        (p) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.royalBlue.withValues(alpha: 0.1),
                            child: Text(
                              p['seatNumber'].toString(),
                              style: const TextStyle(
                                color: AppColors.royalBlue,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          title: Text(p['name'].toString(),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${s.age}: ${p['age']} • $contactPhone'),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              SectionHeader(title: s.fareBreakdown),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _PriceRow(
                        label: '${s.seatFare} (${seats.length}x)',
                        value: formatPkrUrdu(subtotal, s),
                      ),
                      const SizedBox(height: 8),
                      _PriceRow(label: s.taxLabel, value: formatPkrUrdu(tax, s)),
                      const SizedBox(height: 8),
                      _PriceRow(label: s.serviceCharge, value: formatPkrUrdu(serviceCharge, s)),
                      const Divider(height: 22),
                      _PriceRow(
                        label: s.totalPayable,
                        value: formatPkrUrdu(total, s),
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: s.proceedToPayment,
                icon: Icons.payment_rounded,
                onPressed: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.payment,
                    arguments: {
                      'bookingType': 'bus',
                      'totalPkr': total,
                      'summaryTitle':
                          '${s.cityName(schedule.route.originCity)} → ${s.cityName(schedule.route.destinationCity)}',
                      'summarySubtitle':
                          '${schedule.bus.name} • ${s.seats} ${seats.map((seat) => seat.seatNumber).join(', ')}',
                      'payload': {
                        'scheduleId': schedule.id,
                        'seatIds': seats.map((seat) => seat.id).toList(),
                        'passengers': passengers,
                        'contactName': contactName,
                        'contactPhone': contactPhone,
                        'contactEmail': contactEmail,
                      },
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _PriceRow({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            fontSize: bold ? 16 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 18 : 14,
            color: bold ? AppColors.royalBlue : null,
          ),
        ),
      ],
    );
  }
}
