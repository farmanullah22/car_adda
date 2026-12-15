import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class BusBookingSummaryScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final subtotal = seats.fold<int>(0, (sum, s) => sum + s.pricePkr);
    final tax = (subtotal * schedule.taxRate).round();
    final serviceCharge = schedule.serviceChargePkr;
    final total = subtotal + tax + serviceCharge;

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Summary')),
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
                    '${schedule.route.originCity} → ${schedule.route.destinationCity}',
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
                    'Selected Seats: ${seats.map((s) => s.seatNumber).join(', ')}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Passengers'),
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
                      subtitle: Text('Age ${p['age']} • ${p['gender']}'),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Fare Breakdown'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _PriceRow(label: 'Seat Fare (${seats.length}x)', value: AppFormatters.pkr(subtotal)),
                  const SizedBox(height: 8),
                  _PriceRow(label: 'Tax (5%)', value: AppFormatters.pkr(tax)),
                  const SizedBox(height: 8),
                  _PriceRow(label: 'Service Charge', value: AppFormatters.pkr(serviceCharge)),
                  const Divider(height: 22),
                  _PriceRow(
                    label: 'Total Payable',
                    value: AppFormatters.pkr(total),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          AppPrimaryButton(
            label: 'Proceed to Payment',
            icon: Icons.payment_rounded,
            onPressed: () {
              Navigator.of(context).pushNamed(
                AppRoutes.payment,
                arguments: {
                  'bookingType': 'bus',
                  'totalPkr': total,
                  'summaryTitle': '${schedule.route.originCity} → ${schedule.route.destinationCity}',
                  'summarySubtitle':
                      '${schedule.bus.name} • Seats ${seats.map((s) => s.seatNumber).join(', ')}',
                  'payload': {
                    'scheduleId': schedule.id,
                    'seatIds': seats.map((s) => s.id).toList(),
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
