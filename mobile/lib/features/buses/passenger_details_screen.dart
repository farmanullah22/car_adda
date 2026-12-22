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
  final _contactPhoneCtrl = TextEditingController();
  final _contactEmailCtrl = TextEditingController();
  late final List<TextEditingController> _nameCtrls;
  late final List<TextEditingController> _ageCtrls;
  late final List<String> _genders;

  @override
  void initState() {
    super.initState();
    // Do not pre-fill Monshi's personal info for walk-in counter passengers.
    _nameCtrls = List.generate(widget.seats.length, (_) => TextEditingController());
    _ageCtrls = List.generate(widget.seats.length, (_) => TextEditingController(text: '28'));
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
    final phone = _contactPhoneCtrl.text.trim();
    final rawEmail = _contactEmailCtrl.text.trim();
    final email = rawEmail.isEmpty ? 'counter@mardanadda.pk' : rawEmail;

    final passengers = List.generate(widget.seats.length, (i) {
      return {
        'name': _nameCtrls[i].text.trim(),
        'age': int.tryParse(_ageCtrls[i].text.trim()) ?? 28,
        'gender': _genders[i],
        'seatNumber': widget.seats[i].seatNumber,
        'contactPhone': phone,
        'email': email,
      };
    });

    Navigator.of(context).pushNamed(
      AppRoutes.busBookingSummary,
      arguments: {
        'schedule': widget.schedule,
        'seats': widget.seats,
        'passengers': passengers,
        'contactName': _nameCtrls.first.text.trim(),
        'contactPhone': phone,
        'contactEmail': email,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.passengerDetailsTitle)),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ResponsiveCenter(
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.walkInCustomerNote,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                SectionHeader(title: s.t('رابطہ کی معلومات', 'Contact Information')),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _contactPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: s.contactPhone,
                    hintText: '+923001234567',
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().length < 7)
                      ? s.t('درست فون نمبر درج کریں', 'Valid phone required')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contactEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: s.ticketEmailOptional,
                    hintText: 'counter@mardanadda.pk',
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    final val = v?.trim() ?? '';
                    if (val.isNotEmpty && !val.contains('@')) {
                      return s.t('درست ای میل درج کریں', 'Enter valid email');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                SectionHeader(title: s.passengersLabel),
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
                              '${s.passengersLabel} ${i + 1} • ${s.seats} ${seat.seatNumber}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _nameCtrls[i],
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: s.fullName,
                                hintText: s.t('مثلاً طارق محمود', 'e.g. Tariq Mahmood'),
                                prefixIcon: const Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? s.t('مسافر کا نام درج کریں', 'Passenger name required')
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _ageCtrls[i],
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(labelText: s.age),
                                    validator: (v) {
                                      final age = int.tryParse(v ?? '');
                                      if (age == null || age < 1 || age > 120) {
                                        return s.t('درست عمر', 'Valid age');
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _genders[i],
                                    decoration: InputDecoration(labelText: s.gender),
                                    items: [
                                      DropdownMenuItem(value: 'Male', child: Text(s.male)),
                                      DropdownMenuItem(value: 'Female', child: Text(s.female)),
                                      DropdownMenuItem(value: 'Other', child: Text(s.otherGender)),
                                    ],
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
                  label: s.reviewSummary,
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
