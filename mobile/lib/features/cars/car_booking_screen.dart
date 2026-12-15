import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class CarBookingScreen extends ConsumerStatefulWidget {
  final CarModel car;

  const CarBookingScreen({super.key, required this.car});

  @override
  ConsumerState<CarBookingScreen> createState() => _CarBookingScreenState();
}

class _CarBookingScreenState extends ConsumerState<CarBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pickupCtrl;
  final _destCtrl = TextEditingController(text: 'Islamabad Blue Area');
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  final _cnicCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();

  DateTime _pickupDate = DateTime.now().add(const Duration(days: 1));
  DateTime _returnDate = DateTime.now().add(const Duration(days: 2));
  String _pickupTime = '09:00 AM';
  bool _withDriver = true;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _pickupCtrl = TextEditingController(text: '${widget.car.city} City Center');
    _nameCtrl = TextEditingController(text: user?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '+92');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _withDriver = widget.car.driverAvailable;
  }

  @override
  void dispose() {
    _pickupCtrl.dispose();
    _destCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _cnicCtrl.dispose();
    _licenseCtrl.dispose();
    super.dispose();
  }

  int get _days {
    final diff = _returnDate.difference(_pickupDate).inDays;
    return diff < 1 ? 1 : diff;
  }

  Future<void> _pickDate(bool isReturn) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isReturn ? _returnDate : _pickupDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 120)),
    );
    if (picked != null) {
      setState(() {
        if (isReturn) {
          _returnDate = picked.isBefore(_pickupDate) ? _pickupDate : picked;
        } else {
          _pickupDate = picked;
          if (_returnDate.isBefore(_pickupDate)) {
            _returnDate = _pickupDate.add(const Duration(days: 1));
          }
        }
      });
    }
  }

  void _proceedToPayment() {
    if (!_formKey.currentState!.validate()) return;
    final basePrice = widget.car.pricePerDayPkr * _days;
    final driverFee = _withDriver ? widget.car.driverFeePerDayPkr * _days : 0;
    final tax = ((basePrice + driverFee) * 0.05).round();
    const serviceCharge = 250;
    final total = basePrice + driverFee + tax + serviceCharge;

    Navigator.of(context).pushNamed(
      AppRoutes.payment,
      arguments: {
        'bookingType': 'car',
        'totalPkr': total,
        'summaryTitle': widget.car.name,
        'summarySubtitle':
            '${_pickupCtrl.text.trim()} → ${_destCtrl.text.trim()} ($_days day${_days > 1 ? 's' : ''})',
        'payload': {
          'carId': widget.car.id,
          'pickupLocation': _pickupCtrl.text.trim(),
          'destination': _destCtrl.text.trim(),
          'pickupDate': _pickupDate.toIso8601String(),
          'pickupTime': _pickupTime,
          'returnDate': _returnDate.toIso8601String(),
          'withDriver': _withDriver,
          'customerDetails': {
            'fullName': _nameCtrl.text.trim(),
            'phone': _phoneCtrl.text.trim(),
            'email': _emailCtrl.text.trim(),
            'cnicNumber': _cnicCtrl.text.trim(),
            'drivingLicenseNumber': _licenseCtrl.text.trim(),
          },
        },
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final basePrice = widget.car.pricePerDayPkr * _days;
    final driverFee = _withDriver ? widget.car.driverFeePerDayPkr * _days : 0;
    final tax = ((basePrice + driverFee) * 0.05).round();
    const serviceCharge = 250;
    final total = basePrice + driverFee + tax + serviceCharge;

    return Scaffold(
      appBar: AppBar(title: const Text('Reserve Your Ride')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ResponsiveCenter(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Card(
              child: ListTile(
                title: Text(widget.car.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${widget.car.category} • ${AppFormatters.pkr(widget.car.pricePerDayPkr)}/day'),
              ),
            ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Drive Mode'),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: [
                const ButtonSegment(
                  value: true,
                  label: Text('With Driver'),
                  icon: Icon(Icons.person_pin_rounded),
                ),
                ButtonSegment(
                  value: false,
                  enabled: widget.car.selfDriveEligible,
                  label: Text(widget.car.selfDriveEligible ? 'Self-Drive' : 'Driver Required'),
                  icon: const Icon(Icons.directions_car_rounded),
                ),
              ],
              selected: {_withDriver},
              onSelectionChanged: (s) => setState(() => _withDriver = s.first),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _pickupCtrl,
              decoration: const InputDecoration(
                labelText: 'Pickup Location',
                prefixIcon: Icon(Icons.trip_origin_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Pickup location required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _destCtrl,
              decoration: const InputDecoration(
                labelText: 'Destination',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Destination required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(false),
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      'Pickup: ${AppFormatters.dateCompact(_pickupDate)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(true),
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text(
                      'Return: ${AppFormatters.dateCompact(_returnDate)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _pickupTime,
              decoration: const InputDecoration(labelText: 'Pickup Time'),
              items: const ['07:00 AM', '09:00 AM', '12:00 PM', '03:00 PM', '06:00 PM']
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _pickupTime = v ?? '09:00 AM'),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Customer Details'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Name required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              validator: (v) => (v == null || v.trim().length < 7) ? 'Phone required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email Address'),
              validator: (v) => (v == null || !v.contains('@')) ? 'Email required' : null,
            ),
            if (!_withDriver) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _cnicCtrl,
                decoration: const InputDecoration(labelText: 'CNIC Number (Required for Self-Drive)'),
                validator: (v) =>
                    (!_withDriver && (v == null || v.trim().length < 5)) ? 'CNIC required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _licenseCtrl,
                decoration: const InputDecoration(labelText: 'Driving License Number'),
                validator: (v) => (!_withDriver && (v == null || v.trim().length < 4))
                    ? 'Driving license required'
                    : null,
              ),
            ],
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Car Rental ($_days day${_days > 1 ? 's' : ''})'),
                        Text(AppFormatters.pkr(basePrice),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    if (_withDriver) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Chauffeur Fee ($_days day${_days > 1 ? 's' : ''})'),
                          Text(AppFormatters.pkr(driverFee),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tax (5%) & Service Charge'),
                        Text(AppFormatters.pkr(tax + serviceCharge),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(
                          AppFormatters.pkr(total),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: AppColors.royalBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              label: 'Continue to Payment',
              onPressed: _proceedToPayment,
              icon: Icons.payment_rounded,
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
