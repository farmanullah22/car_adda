import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class PassengerDetailsScreen extends ConsumerStatefulWidget {
  final BusScheduleModel schedule;
  final List<BusSeatModel> seats;

  const PassengerDetailsScreen({
    super.key,
    required this.schedule,
    required this.seats,
  });

  @override
  ConsumerState<PassengerDetailsScreen> createState() => _PassengerDetailsScreenState();
}

class _PassengerDetailsScreenState extends ConsumerState<PassengerDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _contactPhoneCtrl;
  late final TextEditingController _contactEmailCtrl;
  late final List<TextEditingController> _nameCtrls;
  late final List<TextEditingController> _ageCtrls;
  late final List<String> _genders;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _contactPhoneCtrl = TextEditingController(text: user?.phone ?? '+92');
    _contactEmailCtrl = TextEditingController(text: user?.email ?? '');
    _nameCtrls = List.generate(
      widget.seats.length,
      (i) => TextEditingController(text: i == 0 ? (user?.fullName ?? '') : ''),
    );
    _ageCtrls = List.generate(widget.seats.length, (_) => TextEditingController(text: '26'));
    _genders = List.generate(widget.seats.length, (_) => 'Male');
  }

  @override
  void dispose() {
    _contactPhoneCtrl.dispose();
    _contactEmailCtrl.dispose();
    for (final c in _nameCtrls) {
      c.dispose();
    }
    for (final c in _ageCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _continueToSummary() {
    if (!_formKey.currentState!.validate()) return;
    final passengers = List.generate(widget.seats.length, (i) {
      return {
        'name': _nameCtrls[i].text.trim(),
        'age': int.tryParse(_ageCtrls[i].text.trim()) ?? 25,
        'gender': _genders[i],
        'seatNumber': widget.seats[i].seatNumber,
        'contactPhone': _contactPhoneCtrl.text.trim(),
        'email': _contactEmailCtrl.text.trim(),
      };
    });

    Navigator.of(context).pushNamed(
      AppRoutes.busBookingSummary,
      arguments: {
        'schedule': widget.schedule,
        'seats': widget.seats,
        'passengers': passengers,
        'contactName': _nameCtrls.first.text.trim(),
        'contactPhone': _contactPhoneCtrl.text.trim(),
        'contactEmail': _contactEmailCtrl.text.trim(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Passenger Details')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ResponsiveCenter(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            const SectionHeader(title: 'Contact Information'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _contactPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact Phone Number',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) => (v == null || v.trim().length < 7) ? 'Valid phone required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contactEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Ticket Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) => (v == null || !v.contains('@')) ? 'Valid email required' : null,
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Passengers'),
            const SizedBox(height: 10),
            ...List.generate(widget.seats.length, (i) {
              final seat = widget.seats[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Passenger ${i + 1} • Seat ${seat.seatNumber}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameCtrls[i],
                          decoration: const InputDecoration(labelText: 'Full Name'),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Passenger name required' : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _ageCtrls[i],
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Age'),
                                validator: (v) {
                                  final age = int.tryParse(v ?? '');
                                  if (age == null || age < 1 || age > 120) {
                                    return 'Valid age';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _genders[i],
                                decoration: const InputDecoration(labelText: 'Gender'),
                                items: const ['Male', 'Female', 'Other']
                                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                                    .toList(),
                                onChanged: (v) => setState(() => _genders[i] = v ?? 'Male'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            AppPrimaryButton(
              label: 'Review Booking Summary',
              onPressed: _continueToSummary,
              icon: Icons.arrow_forward_rounded,
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
