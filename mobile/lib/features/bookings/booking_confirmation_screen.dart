import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final Map<String, dynamic> args;

  const BookingConfirmationScreen({super.key, required this.args});

  Future<void> _downloadPdf(BuildContext context, Map<String, dynamic> booking, bool isBus) async {
    final doc = pw.Document();
    final bookingCode = booking['bookingCode']?.toString() ?? 'N/A';
    final totalPkr = (booking['totalPkr'] as num?)?.toInt() ?? 0;
    final status = booking['status']?.toString() ?? '';
    final paymentStatus = booking['paymentStatus']?.toString() ?? '';

    String detailsLine = '';
    if (isBus) {
      final route = booking['schedule']?['route'];
      final seats = (booking['seatNumbers'] as List<dynamic>? ?? []).join(', ');
      detailsLine =
          'Route: ${route?['originCity'] ?? ''} to ${route?['destinationCity'] ?? ''}\nSeats: $seats';
    } else {
      final car = booking['car'];
      detailsLine =
          'Vehicle: ${car?['name'] ?? ''}\nPickup: ${booking['pickupLocation'] ?? ''} -> ${booking['destination'] ?? ''}';
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Padding(
          padding: const pw.EdgeInsets.all(28),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'MARDAN ADDA — COUNTER PARCHI / TICKET',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 12),
              pw.Divider(),
              pw.SizedBox(height: 12),
              pw.Text('Booking Reference: $bookingCode', style: const pw.TextStyle(fontSize: 15)),
              pw.Text('Booking Status: ${status.toUpperCase()}'),
              pw.Text('Payment Status: ${paymentStatus.toUpperCase()}'),
              pw.SizedBox(height: 12),
              pw.Text(detailsLine, style: const pw.TextStyle(fontSize: 13)),
              pw.SizedBox(height: 16),
              pw.Text(
                'Total Fare: ${AppFormatters.pkr(totalPkr)}',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 24),
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: booking['qrPayload']?.toString() ?? bookingCode,
                width: 120,
                height: 120,
              ),
            ],
          ),
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  void _shareTicket(Map<String, dynamic> booking, bool isBus) {
    final code = booking['bookingCode']?.toString() ?? '';
    final total = AppFormatters.pkr((booking['totalPkr'] as num?)?.toInt() ?? 0);
    final summary = isBus
        ? 'Bus Ticket $code • Seats ${(booking['seatNumbers'] as List<dynamic>? ?? []).join(', ')} • $total'
        : 'Car Rental $code • ${booking['pickupLocation']} to ${booking['destination']} • $total';
    Share.share('Mardan Adda Ticket / Parchi\n$summary\nStatus: ${booking['status']}');
  }

  @override
  Widget build(BuildContext context) {
    final isBus = args['bookingType'] == 'bus';
    final booking = Map<String, dynamic>.from(args['booking'] as Map? ?? {});
    final payment = args['payment'] as Map<String, dynamic>?;
    final bookingCode = booking['bookingCode']?.toString() ?? 'CA-BOOKING';
    final status = booking['status']?.toString() ?? 'confirmed';
    final paymentStatus = booking['paymentStatus']?.toString() ?? 'pending_counter';
    final totalPkr = (booking['totalPkr'] as num?)?.toInt() ?? 0;
    final qrData = booking['qrPayload']?.toString().isNotEmpty == true
        ? booking['qrPayload'].toString()
        : bookingCode;

    final isConfirmed = status == 'confirmed';

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Ticket')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ResponsiveCenter(
          maxWidth: 680,
          child: Column(
            children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: AppColors.navyHeroGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Icon(
                  isConfirmed ? Icons.verified_rounded : Icons.schedule_rounded,
                  color: AppColors.goldenAccent,
                  size: 52,
                ),
                const SizedBox(height: 12),
                Text(
                  isConfirmed ? 'Reservation Confirmed!' : 'Seats Held — Payment Pending',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Booking ID: $bookingCode',
                  style: const TextStyle(
                    color: AppColors.goldenAccent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                if (payment != null && payment['gatewayMessage'] != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    payment['gatewayMessage'].toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: QrImageView(
                      data: qrData,
                      size: 160,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  if (isBus) ...[
                    _TicketRow(
                      label: 'Route',
                      value:
                          '${booking['schedule']?['route']?['originCity'] ?? ''} → ${booking['schedule']?['route']?['destinationCity'] ?? ''}',
                    ),
                    _TicketRow(
                      label: 'Coach',
                      value: booking['schedule']?['bus']?['name']?.toString() ?? 'Coach',
                    ),
                    _TicketRow(
                      label: 'Seats',
                      value: (booking['seatNumbers'] as List<dynamic>? ?? []).join(', '),
                    ),
                  ] else ...[
                    _TicketRow(
                      label: 'Vehicle',
                      value: booking['car']?['name']?.toString() ?? 'Car',
                    ),
                    _TicketRow(
                      label: 'Route',
                      value: '${booking['pickupLocation'] ?? ''} → ${booking['destination'] ?? ''}',
                    ),
                    _TicketRow(
                      label: 'Drive Mode',
                      value: booking['withDriver'] == true ? 'With Chauffeur' : 'Self-Drive',
                    ),
                  ],
                  _TicketRow(label: 'Payment Status', value: paymentStatus.toUpperCase()),
                  _TicketRow(label: 'Total Amount', value: AppFormatters.pkr(totalPkr)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _downloadPdf(context, booking, isBus),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('PDF Ticket'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _shareTicket(booking, isBus),
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('Share Ticket'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppPrimaryButton(
            label: 'Back to Home',
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.mainShell,
              (_) => false,
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  final String label;
  final String value;

  const _TicketRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
