import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class BusDetailsScreen extends ConsumerStatefulWidget {
  final String scheduleOrBusId;

  const BusDetailsScreen({super.key, required this.scheduleOrBusId});

  @override
  ConsumerState<BusDetailsScreen> createState() => _BusDetailsScreenState();
}

class _BusDetailsScreenState extends ConsumerState<BusDetailsScreen> {
  bool _loading = true;
  String? _error;
  BusModel? _bus;
  BusScheduleModel? _selectedSchedule;
  List<ReviewModel> _reviews = [];
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.get('/buses/${widget.scheduleOrBusId}');
      final data = res.data['data'] as Map<String, dynamic>;
      final bus = BusModel.fromJson(data['bus'] as Map<String, dynamic>);
      final scheduleJson = data['selectedSchedule'] as Map<String, dynamic>?;
      final reviewsJson = data['reviews'] as List<dynamic>? ?? [];

      bool fav = false;
      try {
        final favRes = await client.dio.get('/favorites');
        final favs = favRes.data['data']['favorites'] as List<dynamic>;
        fav = favs.any((f) => f['targetType'] == 'Bus' && f['targetId']?['_id'] == bus.id);
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _bus = bus;
        _selectedSchedule =
            scheduleJson != null ? BusScheduleModel.fromJson(scheduleJson) : null;
        _reviews = reviewsJson
            .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
            .toList();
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
    if (_bus == null) return;
    final client = ref.read(dioClientProvider);
    try {
      if (_isFavorite) {
        await client.dio.delete('/favorites/${_bus!.id}');
      } else {
        await client.dio.post('/favorites', data: {'targetType': 'Bus', 'targetId': _bus!.id});
      }
      setState(() => _isFavorite = !_isFavorite);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(client.parseError(e).message)),
        );
      }
    }
  }

  IconData _amenityIcon(String amenity) {
    final lower = amenity.toLowerCase();
    if (lower.contains('wi-fi')) return Icons.wifi_rounded;
    if (lower.contains('ac')) return Icons.ac_unit_rounded;
    if (lower.contains('charg')) return Icons.bolt_rounded;
    if (lower.contains('blanket')) return Icons.bed_rounded;
    if (lower.contains('food')) return Icons.restaurant_rounded;
    return Icons.tv_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final apiBase = ref.watch(apiBaseUrlProvider);

    return Scaffold(
      body: _loading
          ? const SafeArea(child: Padding(padding: EdgeInsets.all(20), child: ShimmerCardList()))
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _loadDetails)
              : _bus == null
                  ? const EmptyStateView(
                      icon: Icons.directions_bus_outlined,
                      title: 'Bus unavailable',
                      subtitle: 'Details could not be loaded.',
                    )
                  : CustomScrollView(
                      slivers: [
                        SliverAppBar(
                          expandedHeight: 250,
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
                              imageRef: _bus!.primaryImage,
                              apiBaseUrl: apiBase,
                              borderRadius: BorderRadius.zero,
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
                                    spacing: 10,
                                    runSpacing: 8,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    alignment: WrapAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: AppColors.royalBlue.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${_bus!.busType} Coach',
                                          style: const TextStyle(
                                            color: AppColors.royalBlue,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded, color: AppColors.goldenAccent),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${_bus!.rating.toStringAsFixed(1)} (${_bus!.reviewCount} reviews)',
                                            style: const TextStyle(fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                              const SizedBox(height: 12),
                              Text(
                                _bus!.name,
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_bus!.company?.name ?? ''} • ${_bus!.registrationNumber}',
                                style: const TextStyle(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 12),
                              Text(_bus!.description, style: const TextStyle(height: 1.5)),
                              if (_selectedSchedule != null) ...[
                                const SizedBox(height: 20),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_selectedSchedule!.route.originCity} → ${_selectedSchedule!.route.destinationCity}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Departure: ${AppFormatters.dateShort(_selectedSchedule!.departureTime)} at ${AppFormatters.timeOnly(_selectedSchedule!.departureTime)}',
                                        ),
                                        Text(
                                          'Terminal: ${_selectedSchedule!.route.originTerminal}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Arrival: ${AppFormatters.timeOnly(_selectedSchedule!.arrivalTime)} (${AppFormatters.durationFromMinutes(_selectedSchedule!.route.estimatedDurationMinutes)})',
                                        ),
                                        Text(
                                          'Drop-off: ${_selectedSchedule!.route.destinationTerminal}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              const SectionHeader(title: 'Onboard Amenities'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: _bus!.amenities
                                    .map(
                                      (a) => Chip(
                                        avatar: Icon(_amenityIcon(a), size: 18, color: AppColors.royalBlue),
                                        label: Text(a),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 20),
                              const SectionHeader(title: 'Cancellation Policy'),
                              const SizedBox(height: 8),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.verified_user_outlined, color: AppColors.royalBlue),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _bus!.cancellationPolicy,
                                          style: const TextStyle(fontSize: 13, height: 1.45),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const SectionHeader(title: 'Passenger Reviews'),
                              const SizedBox(height: 8),
                              if (_reviews.isEmpty)
                                const Text('No passenger reviews yet.')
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
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(r.authorName,
                                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                                Row(
                                                  children: [
                                                    const Icon(Icons.star_rounded,
                                                        size: 16, color: AppColors.goldenAccent),
                                                    Text(' ${r.rating}'),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            if (r.title.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(r.title,
                                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                                            ],
                                            const SizedBox(height: 4),
                                            Text(r.comment, style: const TextStyle(fontSize: 13)),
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
      bottomNavigationBar: _selectedSchedule == null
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
                            const Text('Starting Fare', style: TextStyle(fontSize: 11)),
                            Text(
                              AppFormatters.pkr(_selectedSchedule!.startingPricePkr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.royalBlue,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: AppPrimaryButton(
                          label: 'Select Seats (${_selectedSchedule!.availableSeats})',
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.seatSelection,
                            arguments: _selectedSchedule,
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
