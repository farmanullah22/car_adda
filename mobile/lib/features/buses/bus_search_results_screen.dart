import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class BusSearchResultsScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> initialArgs;

  const BusSearchResultsScreen({super.key, this.initialArgs = const {}});

  @override
  ConsumerState<BusSearchResultsScreen> createState() => _BusSearchResultsScreenState();
}

class _BusSearchResultsScreenState extends ConsumerState<BusSearchResultsScreen> {
  late String _originCity;
  late String _destinationCity;
  String? _dateIso;
  int _passengers = 1;
  String _selectedBusType = 'All';
  String _sortBy = 'departure';

  bool _loading = true;
  String? _error;
  List<BusScheduleModel> _schedules = [];

  static const _busTypes = ['All', 'Sleeper', 'Luxury', 'Executive', 'Standard'];

  @override
  void initState() {
    super.initState();
    _originCity = widget.initialArgs['originCity']?.toString() ?? 'Peshawar';
    _destinationCity = widget.initialArgs['destinationCity']?.toString() ?? 'Islamabad';
    _dateIso = widget.initialArgs['date']?.toString();
    _passengers = (widget.initialArgs['passengers'] as num?)?.toInt() ?? 1;
    _selectedBusType = widget.initialArgs['busType']?.toString() ?? 'All';
    _search();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final params = <String, dynamic>{
        'originCity': _originCity,
        'destinationCity': _destinationCity,
        'passengers': _passengers,
        'sortBy': _sortBy,
      };
      if (_selectedBusType != 'All') params['busType'] = _selectedBusType;
      // Note: omit strict date if user chooses All Upcoming Dates so results always show cleanly
      if (_dateIso != null && _dateIso!.isNotEmpty) {
        params['date'] = _dateIso;
      }

      var res = await client.dio.get('/buses/search', queryParameters: params);
      var list = (res.data['data']['schedules'] as List<dynamic>)
          .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
          .toList();

      // If exact date had 0 departures, query all upcoming dates on that route automatically
      if (list.isEmpty && params.containsKey('date')) {
        params.remove('date');
        res = await client.dio.get('/buses/search', queryParameters: params);
        list = (res.data['data']['schedules'] as List<dynamic>)
            .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      if (!mounted) return;
      setState(() {
        _schedules = list;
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

  Future<void> _openFilterDialog() async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Modify Search', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _originCity,
                  decoration: const InputDecoration(labelText: 'Departure City'),
                  items: ApiConstants.pakistanCities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModalState(() => _originCity = v ?? _originCity),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _destinationCity,
                  decoration: const InputDecoration(labelText: 'Destination City'),
                  items: ApiConstants.pakistanCities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModalState(() => _destinationCity = v ?? _destinationCity),
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  label: 'Apply Search',
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    setState(() {});
                    _search();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apiBase = ref.watch(apiBaseUrlProvider);
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${s.cityName(_originCity)} → ${s.cityName(_destinationCity)}',
                style: const TextStyle(fontSize: 17)),
            Text(
              '$_passengers ${s.passengersLabel} • ${_schedules.length} ${s.t('بسیں دستیاب', 'buses found')}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.tune_rounded), onPressed: _openFilterDialog),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) {
              setState(() => _sortBy = v);
              _search();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'departure', child: Text(s.t('سب سے پہلے روانگی', 'Earliest Departure'))),
              PopupMenuItem(value: 'price_asc', child: Text(s.t('کم کرایہ پہلے', 'Price: Low to High'))),
              PopupMenuItem(value: 'price_desc', child: Text(s.t('زیادہ کرایہ پہلے', 'Price: High to Low'))),
            ],
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 960,
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _busTypes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final type = _busTypes[idx];
                  final selected = _selectedBusType == type;
                  return ChoiceChip(
                    label: Text(type),
                    selected: selected,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedBusType = type);
                      _search();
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
                      child: ShimmerCardList(count: 4, height: 185),
                    )
                  : _error != null
                      ? ErrorStateView(message: _error!, onRetry: _search)
                      : _schedules.isEmpty
                          ? EmptyStateView(
                              icon: Icons.directions_bus_outlined,
                              title: s.t('اس فلٹر پر کوئی بس موجود نہیں', 'No buses on this filter'),
                              subtitle: s.t(
                                'شہر تبدیل کر کے یا فلٹر ہٹا کر دوبارہ تلاش کریں۔',
                                'Try switching departure/destination cities or resetting the bus category filter.',
                              ),
                              actionLabel: s.t('تمام بسیں دکھائیں', 'Show All Buses'),
                              onAction: () {
                                setState(() => _selectedBusType = 'All');
                                _search();
                              },
                            )
                          : RefreshIndicator(
                              onRefresh: _search,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _schedules.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 16),
                                itemBuilder: (context, idx) {
                                  final s = _schedules[idx];
                                  return _BusResultCard(
                                    schedule: s,
                                    apiBase: apiBase,
                                    onViewDetails: () => Navigator.of(context).pushNamed(
                                      AppRoutes.busDetails,
                                      arguments: s.id,
                                    ),
                                    onViewSeats: () => Navigator.of(context).pushNamed(
                                      AppRoutes.seatSelection,
                                      arguments: s,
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

class _BusResultCard extends StatelessWidget {
  final BusScheduleModel schedule;
  final String apiBase;
  final VoidCallback onViewDetails;
  final VoidCallback onViewSeats;

  const _BusResultCard({
    required this.schedule,
    required this.apiBase,
    required this.onViewDetails,
    required this.onViewSeats,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onViewDetails,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AppVehicleImage(
                  imageRef: schedule.bus.primaryImage,
                  apiBaseUrl: apiBase,
                  width: double.infinity,
                  height: 138,
                  borderRadius: BorderRadius.zero,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${schedule.bus.busType} Coach',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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
                          schedule.bus.rating.toStringAsFixed(1),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          schedule.bus.company?.name ?? schedule.bus.name,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                      Text(
                        '${schedule.availableSeats} seats left',
                        style: const TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppFormatters.timeOnly(schedule.departureTime),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          Text(
                            schedule.route.originCity,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              AppFormatters.durationFromMinutes(
                                schedule.route.estimatedDurationMinutes,
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.royalBlue,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const SizedBox(width: 8),
                                const Icon(Icons.circle, size: 7, color: AppColors.royalBlue),
                                Expanded(
                                  child: Container(height: 1.5, color: AppColors.borderLight),
                                ),
                                const Icon(
                                  Icons.directions_bus_rounded,
                                  size: 16,
                                  color: AppColors.royalBlue,
                                ),
                                Expanded(
                                  child: Container(height: 1.5, color: AppColors.borderLight),
                                ),
                                const Icon(Icons.circle, size: 7, color: AppColors.goldenAccent),
                                const SizedBox(width: 8),
                              ],
                            ),
                            Text(
                              AppFormatters.dateCompact(schedule.departureTime),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.timeOnly(schedule.arrivalTime),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          Text(
                            schedule.route.destinationCity,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: schedule.bus.amenities
                        .take(4)
                        .map(
                          (a) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.royalBlue.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              a,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.royalBlue,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const Divider(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Starting from',
                              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                            Text(
                              AppFormatters.pkr(schedule.startingPricePkr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppColors.royalBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: onViewSeats,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(122, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(Directionality.of(context) == TextDirection.rtl ? 'سیٹیں دیکھیں' : 'View Seats'),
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
