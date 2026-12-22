import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class CarSearchScreen extends ConsumerStatefulWidget {
  const CarSearchScreen({super.key});

  @override
  ConsumerState<CarSearchScreen> createState() => _CarSearchScreenState();
}

class _CarSearchScreenState extends ConsumerState<CarSearchScreen> {
  String _selectedCity = 'All';
  String _selectedCategory = 'All';
  bool _withDriverOnly = false;
  bool _loading = true;
  String? _error;
  List<CarModel> _cars = [];

  static const _categories = ['All', 'Economy', 'Sedan', 'SUV', 'Luxury', 'Family'];
  static const _cities = ['All', 'Mardan', 'Islamabad', 'Peshawar', 'Lahore', 'Swat'];

  @override
  void initState() {
    super.initState();
    _searchCars();
  }

  Future<void> _searchCars() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final params = <String, dynamic>{};
      if (_selectedCity != 'All') params['city'] = _selectedCity;
      if (_selectedCategory != 'All') params['category'] = _selectedCategory;
      if (_withDriverOnly) params['withDriver'] = 'true';

      final res = await client.dio.get('/cars/search', queryParameters: params);
      final list = (res.data['data']['cars'] as List<dynamic>)
          .map((e) => CarModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _cars = list;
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
    final apiBase = ref.watch(apiBaseUrlProvider);
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('کار بکنگ اور ڈرائیور سروس', 'Car Rentals & Chauffeurs'))),
      body: ResponsiveCenter(
        maxWidth: 1020,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedCity,
                      decoration: const InputDecoration(
                        labelText: 'Pickup City',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: _cities
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        setState(() => _selectedCity = v ?? 'All');
                        _searchCars();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilterChip(
                    label: const Text('With Driver'),
                    selected: _withDriverOnly,
                    onSelected: (v) {
                      setState(() => _withDriverOnly = v);
                      _searchCars();
                    },
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final cat = _categories[idx];
                  final selected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedCategory = cat);
                      _searchCars();
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: ShimmerCardList(count: 4, height: 195),
                    )
                  : _error != null
                      ? ErrorStateView(message: _error!, onRetry: _searchCars)
                      : _cars.isEmpty
                          ? EmptyStateView(
                              icon: Icons.directions_car_outlined,
                              title: 'No matching cars',
                              subtitle: 'Try another pickup city or vehicle category.',
                              actionLabel: 'Reset Filters',
                              onAction: () {
                                setState(() {
                                  _selectedCity = 'All';
                                  _selectedCategory = 'All';
                                  _withDriverOnly = false;
                                });
                                _searchCars();
                              },
                            )
                          : RefreshIndicator(
                              onRefresh: _searchCars,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _cars.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 16),
                                itemBuilder: (context, idx) {
                                  final car = _cars[idx];
                                  return _CarCard(
                                    car: car,
                                    apiBase: apiBase,
                                    onDetails: () => Navigator.of(context).pushNamed(
                                      AppRoutes.carDetails,
                                      arguments: car.id,
                                    ),
                                    onBookNow: () => Navigator.of(context).pushNamed(
                                      AppRoutes.carBooking,
                                      arguments: car,
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarCard extends StatelessWidget {
  final CarModel car;
  final String apiBase;
  final VoidCallback onDetails;
  final VoidCallback onBookNow;

  const _CarCard({
    required this.car,
    required this.apiBase,
    required this.onDetails,
    required this.onBookNow,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onDetails,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AppVehicleImage(
                  imageRef: car.primaryImage,
                  apiBaseUrl: apiBase,
                  width: double.infinity,
                  height: 152,
                  borderRadius: BorderRadius.zero,
                  fallbackIcon: Icons.directions_car_rounded,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${car.category} • ${car.city}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star_rounded, color: AppColors.goldenAccent, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          car.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    car.name,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${car.brand} ${car.model} • ${car.year}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _SpecPill(icon: Icons.settings_rounded, text: car.transmission),
                      _SpecPill(icon: Icons.local_gas_station_rounded, text: car.fuelType),
                      _SpecPill(icon: Icons.people_rounded, text: '${car.passengerCapacity} Seats'),
                      if (car.acAvailable) const _SpecPill(icon: Icons.ac_unit_rounded, text: 'AC'),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppFormatters.pkr(car.pricePerDayPkr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.royalBlue,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Text('per day',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: onBookNow,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(118, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Book Now'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SpecPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.royalBlue),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
