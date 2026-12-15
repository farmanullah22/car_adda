import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class CarDetailsScreen extends ConsumerStatefulWidget {
  final String carId;

  const CarDetailsScreen({super.key, required this.carId});

  @override
  ConsumerState<CarDetailsScreen> createState() => _CarDetailsScreenState();
}

class _CarDetailsScreenState extends ConsumerState<CarDetailsScreen> {
  bool _loading = true;
  String? _error;
  CarModel? _car;
  List<ReviewModel> _reviews = [];
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _loadCar();
  }

  Future<void> _loadCar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.get('/cars/${widget.carId}');
      final data = res.data['data'] as Map<String, dynamic>;
      final car = CarModel.fromJson(data['car'] as Map<String, dynamic>);
      final reviews = (data['reviews'] as List<dynamic>? ?? [])
          .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
          .toList();

      bool fav = false;
      try {
        final favRes = await client.dio.get('/favorites');
        final favs = favRes.data['data']['favorites'] as List<dynamic>;
        fav = favs.any((f) => f['targetType'] == 'Car' && f['targetId']?['_id'] == car.id);
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _car = car;
        _reviews = reviews;
        _isFavorite = fav;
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

  Future<void> _toggleFavorite() async {
    if (_car == null) return;
    final client = ref.read(dioClientProvider);
    try {
      if (_isFavorite) {
        await client.dio.delete('/favorites/${_car!.id}');
      } else {
        await client.dio.post('/favorites', data: {'targetType': 'Car', 'targetId': _car!.id});
      }
      setState(() => _isFavorite = !_isFavorite);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final apiBase = ref.watch(apiBaseUrlProvider);

    return Scaffold(
      body: _loading
          ? const SafeArea(child: Padding(padding: EdgeInsets.all(20), child: ShimmerCardList()))
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _loadCar)
              : _car == null
                  ? const EmptyStateView(
                      icon: Icons.directions_car_outlined,
                      title: 'Car unavailable',
                      subtitle: 'Vehicle details could not be loaded.',
                    )
                  : CustomScrollView(
                      slivers: [
                        SliverAppBar(
                          expandedHeight: 240,
                          pinned: true,
                          actions: [
                            IconButton(
                              onPressed: _toggleFavorite,
                              icon: CircleAvatar(
                                backgroundColor: Colors.black45,
                                child: Icon(
                                  _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: _isFavorite ? AppColors.goldenAccent : Colors.white,
                                ),
                              ),
                            ),
                          ],
                          flexibleSpace: FlexibleSpaceBar(
                            background: AppVehicleImage(
                              imageRef: _car!.primaryImage,
                              apiBaseUrl: apiBase,
                              borderRadius: BorderRadius.zero,
                              fallbackIcon: Icons.directions_car_rounded,
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.all(20),
                          sliver: SliverToBoxAdapter(
                            child: ResponsiveCenter(
                              maxWidth: 880,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Chip(label: Text(_car!.category)),
                                      Chip(
                                        label: Text(_car!.driverAvailable
                                            ? 'Chauffeur Available'
                                            : 'Self-Drive Only'),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded,
                                              color: AppColors.goldenAccent),
                                          Text(' ${_car!.rating.toStringAsFixed(1)}'),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _car!.name,
                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  Text(
                                    '${_car!.brand} ${_car!.model} • ${_car!.year} • Available in ${_car!.city}',
                                    style: const TextStyle(color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 18),
                                  const SectionHeader(title: 'Vehicle Specifications'),
                                  const SizedBox(height: 10),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final cols = constraints.maxWidth >= 680 ? 4 : 2;
                                      return GridView.builder(
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: 4,
                                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: cols,
                                          mainAxisSpacing: 10,
                                          crossAxisSpacing: 10,
                                          mainAxisExtent: 74,
                                        ),
                                        itemBuilder: (_, idx) {
                                          final specs = [
                                            ('Transmission', _car!.transmission),
                                            ('Fuel Type', _car!.fuelType),
                                            ('Capacity', '${_car!.passengerCapacity} Passengers'),
                                            (
                                              'Engine',
                                              _car!.specs['engine']?.toString() ?? 'Standard',
                                            ),
                                          ];
                                          return _SpecTile(
                                            label: specs[idx].$1,
                                            value: specs[idx].$2,
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  const SectionHeader(title: 'Included Services'),
                                  const SizedBox(height: 8),
                                  ..._car!.includedServices.map(
                                    (s) => Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.check_circle_rounded,
                                              size: 18, color: AppColors.success),
                                          const SizedBox(width: 8),
                                          Expanded(child: Text(s)),
                                        ],
                                      ),
                                    ),
                                  ),
                              const SizedBox(height: 18),
                              const SectionHeader(title: 'Rental Terms & Eligibility'),
                              const SizedBox(height: 8),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Text(
                                    _car!.termsAndConditions,
                                    style: const TextStyle(fontSize: 13, height: 1.45),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              const SectionHeader(title: 'Customer Reviews'),
                              const SizedBox(height: 8),
                              if (_reviews.isEmpty)
                                const Text('No customer reviews yet.')
                              else
                                ..._reviews.map(
                                  (r) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(r.authorName,
                                                style: const TextStyle(fontWeight: FontWeight.w700)),
                                            const SizedBox(height: 4),
                                            Text(r.comment),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 90),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
      bottomNavigationBar: _car == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  border: Border(top: BorderSide(color: AppColors.borderLight)),
                ),
                child: ResponsiveCenter(
                  maxWidth: 880,
                  child: Row(
                    children: [
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppFormatters.pkr(_car!.pricePerDayPkr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.royalBlue,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Text(
                              'per day (+driver if selected)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: AppPrimaryButton(
                          label: 'Reserve Car',
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.carBooking,
                            arguments: _car,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  final String label;
  final String value;

  const _SpecTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
