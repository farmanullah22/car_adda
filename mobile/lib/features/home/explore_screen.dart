import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _mode = 'buses'; // buses | cars
  bool _loading = true;
  String? _error;
  List<BusScheduleModel> _schedules = [];
  List<CarModel> _cars = [];

  @override
  void initState() {
    super.initState();
    _loadExplore();
  }

  Future<void> _loadExplore() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await Future.wait([
        client.dio.get('/buses'),
        client.dio.get('/cars'),
      ]);
      if (!mounted) return;
      setState(() {
        _schedules = (res[0].data['data']['schedules'] as List<dynamic>)
            .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _cars = (res[1].data['data']['cars'] as List<dynamic>)
            .map((e) => CarModel.fromJson(e as Map<String, dynamic>))
            .toList();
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Fleet & Routes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.of(context).pushNamed(
              _mode == 'buses' ? AppRoutes.busSearch : AppRoutes.carSearch,
            ),
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 1080,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'buses',
                    label: Text('Buses & Sleepers'),
                    icon: Icon(Icons.directions_bus_rounded),
                  ),
                  ButtonSegment(
                    value: 'cars',
                    label: Text('Car Rentals'),
                    icon: Icon(Icons.directions_car_rounded),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: ShimmerCardList(count: 4),
                    )
                  : _error != null
                      ? ErrorStateView(message: _error!, onRetry: _loadExplore)
                      : RefreshIndicator(
                          onRefresh: _loadExplore,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final isTwoCol = constraints.maxWidth >= 740;
                              final count = _mode == 'buses' ? _schedules.length : _cars.length;

                              if (isTwoCol) {
                                return GridView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: count,
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                    mainAxisExtent: 126,
                                  ),
                                  itemBuilder: (context, idx) => _mode == 'buses'
                                      ? _ExploreBusTile(
                                          schedule: _schedules[idx],
                                          apiBase: apiBase,
                                          onTap: () => Navigator.of(context).pushNamed(
                                            AppRoutes.busDetails,
                                            arguments: _schedules[idx].id,
                                          ),
                                        )
                                      : _ExploreCarTile(
                                          car: _cars[idx],
                                          apiBase: apiBase,
                                          onTap: () => Navigator.of(context).pushNamed(
                                            AppRoutes.carDetails,
                                            arguments: _cars[idx].id,
                                          ),
                                        ),
                                );
                              }

                              return ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: count,
                                separatorBuilder: (_, _) => const SizedBox(height: 14),
                                itemBuilder: (context, idx) => _mode == 'buses'
                                    ? _ExploreBusTile(
                                        schedule: _schedules[idx],
                                        apiBase: apiBase,
                                        onTap: () => Navigator.of(context).pushNamed(
                                          AppRoutes.busDetails,
                                          arguments: _schedules[idx].id,
                                        ),
                                      )
                                    : _ExploreCarTile(
                                        car: _cars[idx],
                                        apiBase: apiBase,
                                        onTap: () => Navigator.of(context).pushNamed(
                                          AppRoutes.carDetails,
                                          arguments: _cars[idx].id,
                                        ),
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

class _ExploreBusTile extends StatelessWidget {
  final BusScheduleModel schedule;
  final String apiBase;
  final VoidCallback onTap;

  const _ExploreBusTile({
    required this.schedule,
    required this.apiBase,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            AppVehicleImage(
              imageRef: schedule.bus.primaryImage,
              apiBaseUrl: apiBase,
              width: 108,
              height: 124,
              borderRadius: BorderRadius.zero,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.royalBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            schedule.bus.busType,
                            style: const TextStyle(
                              color: AppColors.royalBlue,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${schedule.availableSeats} left',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${schedule.route.originCity} → ${schedule.route.destinationCity}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppFormatters.dateCompact(schedule.departureTime)} • ${AppFormatters.timeOnly(schedule.departureTime)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppFormatters.pkr(schedule.startingPricePkr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.royalBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreCarTile extends StatelessWidget {
  final CarModel car;
  final String apiBase;
  final VoidCallback onTap;

  const _ExploreCarTile({
    required this.car,
    required this.apiBase,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            AppVehicleImage(
              imageRef: car.primaryImage,
              apiBaseUrl: apiBase,
              width: 108,
              height: 124,
              borderRadius: BorderRadius.zero,
              fallbackIcon: Icons.directions_car_rounded,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      car.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${car.category} • ${car.transmission} • ${car.passengerCapacity} Seats',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '${AppFormatters.pkr(car.pricePerDayPkr)}/day',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.royalBlue,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          car.city,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
