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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _searchMode = 'bus'; // bus | car
  String _fromCity = 'Mardan';
  String _toCity = 'Peshawar';
  DateTime _departureDate = DateTime.now().add(const Duration(days: 1));
  DateTime? _returnDate;
  int _passengers = 1;
  bool _isRoundTrip = false;

  bool _loading = true;
  String? _error;
  List<BusScheduleModel> _featuredSchedules = [];
  List<CarModel> _featuredCars = [];
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final results = await Future.wait([
        client.dio.get('/buses'),
        client.dio.get('/cars', queryParameters: {'featured': 'true'}),
        client.dio.get('/notifications'),
      ]);

      final schedulesJson = results[0].data['data']['schedules'] as List<dynamic>;
      final carsJson = results[1].data['data']['cars'] as List<dynamic>;
      final unread = (results[2].data['data']['unreadCount'] as num?)?.toInt() ?? 0;

      if (!mounted) return;
      setState(() {
        _featuredSchedules = schedulesJson
            .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
            .take(8)
            .toList();
        _featuredCars =
            carsJson.map((e) => CarModel.fromJson(e as Map<String, dynamic>)).toList();
        _unreadNotifications = unread;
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

  Future<void> _pickCity({required bool isOrigin}) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              isOrigin ? 'Select Departure City' : 'Select Destination City',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: ApiConstants.pakistanCities
                    .map(
                      (city) => ListTile(
                        leading: const Icon(Icons.location_on_outlined, color: AppColors.royalBlue),
                        title: Text(city, style: const TextStyle(fontWeight: FontWeight.w600)),
                        onTap: () => Navigator.of(ctx).pop(city),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      setState(() {
        if (isOrigin) {
          _fromCity = selected;
        } else {
          _toCity = selected;
        }
      });
    }
  }

  Future<void> _pickDate({required bool isReturn}) async {
    final initial = isReturn ? (_returnDate ?? _departureDate) : _departureDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        if (isReturn) {
          _returnDate = picked;
        } else {
          _departureDate = picked;
        }
      });
    }
  }

  void _searchBuses({String? busType}) {
    Navigator.of(context).pushNamed(
      AppRoutes.busSearch,
      arguments: {
        'originCity': _fromCity,
        'destinationCity': _toCity,
        'date': AppFormatters.isoDate(_departureDate),
        'passengers': _passengers,
        'busType': busType ?? 'All',
      },
    );
  }

  void _executePrimarySearch() {
    if (_searchMode == 'car') {
      Navigator.of(context).pushNamed(AppRoutes.carSearch);
    } else {
      _searchBuses();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final s = ref.watch(stringsProvider);
    final apiBase = ref.watch(apiBaseUrlProvider);
    final firstName = (user?.fullName ?? s.appName).split(' ').first;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 760;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                decoration: const BoxDecoration(
                  gradient: AppColors.navyHeroGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                ),
                child: SafeArea(
                  bottom: false,
                  child: ResponsiveCenter(
                    maxWidth: 1080,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 23,
                              backgroundColor: AppColors.goldenAccent,
                              child: Text(
                                firstName.isNotEmpty ? firstName[0].toUpperCase() : 'T',
                                style: const TextStyle(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${s.appName} • ${s.navCounter}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 19,
                                    ),
                                  ),
                                  Text(
                                    '${s.roleLabel(user?.role ?? 'monshi')}: $firstName',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Stack(
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      Navigator.of(context).pushNamed(AppRoutes.notifications),
                                  icon: const Icon(
                                    Icons.notifications_none_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                if (_unreadNotifications > 0)
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: const BoxDecoration(
                                        color: AppColors.goldenAccent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '$_unreadNotifications',
                                        style: const TextStyle(
                                          color: AppColors.primaryNavy,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Card(
                          elevation: 6,
                          shadowColor: Colors.black.withValues(alpha: 0.2),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    SegmentedButton<String>(
                                      segments: [
                                        ButtonSegment(
                                          value: 'bus',
                                          label: Text(s.busesTab),
                                          icon: const Icon(Icons.directions_bus_rounded, size: 17),
                                        ),
                                        ButtonSegment(
                                          value: 'car',
                                          label: Text(s.carsTab),
                                          icon: const Icon(Icons.directions_car_rounded, size: 17),
                                        ),
                                      ],
                                      selected: {_searchMode},
                                      onSelectionChanged: (sel) =>
                                          setState(() => _searchMode = sel.first),
                                    ),
                                    Wrap(
                                      spacing: 6,
                                      children: [
                                        ChoiceChip(
                                          label: Text(s.oneWay),
                                          selected: !_isRoundTrip,
                                          onSelected: (_) => setState(() {
                                            _isRoundTrip = false;
                                            _returnDate = null;
                                          }),
                                          labelStyle: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: !_isRoundTrip ? Colors.white : null,
                                          ),
                                        ),
                                        ChoiceChip(
                                          label: Text(s.roundTrip),
                                          selected: _isRoundTrip,
                                          onSelected: (_) => setState(() {
                                            _isRoundTrip = true;
                                            _returnDate ??=
                                                _departureDate.add(const Duration(days: 2));
                                          }),
                                          labelStyle: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _isRoundTrip ? Colors.white : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                if (isWide)
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: _LocationPickerTile(
                                          label: s.fromCity,
                                          value: s.cityName(_fromCity),
                                          icon: Icons.trip_origin_rounded,
                                          onTap: () => _pickCity(isOrigin: true),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => setState(() {
                                          final tmp = _fromCity;
                                          _fromCity = _toCity;
                                          _toCity = tmp;
                                        }),
                                        icon: const Icon(Icons.swap_horiz_rounded,
                                            color: AppColors.royalBlue),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: _LocationPickerTile(
                                          label: s.toCity,
                                          value: s.cityName(_toCity),
                                          icon: Icons.location_on_rounded,
                                          onTap: () => _pickCity(isOrigin: false),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 2,
                                        child: _LocationPickerTile(
                                          label: s.departure,
                                          value: AppFormatters.dateCompact(_departureDate),
                                          icon: Icons.calendar_today_rounded,
                                          onTap: () => _pickDate(isReturn: false),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 2,
                                        child: _isRoundTrip
                                            ? _LocationPickerTile(
                                                label: s.returnLabel,
                                                value: AppFormatters.dateCompact(
                                                  _returnDate ?? _departureDate,
                                                ),
                                                icon: Icons.event_repeat_rounded,
                                                onTap: () => _pickDate(isReturn: true),
                                              )
                                            : _PassengersPickerTile(
                                                passengers: _passengers,
                                                onTap: () => setState(() {
                                                  _passengers =
                                                      _passengers >= 6 ? 1 : _passengers + 1;
                                                }),
                                              ),
                                      ),
                                    ],
                                  )
                                else ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _LocationPickerTile(
                                          label: s.fromCity,
                                          value: s.cityName(_fromCity),
                                          icon: Icons.trip_origin_rounded,
                                          onTap: () => _pickCity(isOrigin: true),
                                        ),
                                      ),
                                      IconButton(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        constraints: const BoxConstraints(),
                                        onPressed: () => setState(() {
                                          final tmp = _fromCity;
                                          _fromCity = _toCity;
                                          _toCity = tmp;
                                        }),
                                        icon: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: AppColors.royalBlue.withValues(alpha: 0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.swap_horiz_rounded,
                                            color: AppColors.royalBlue,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: _LocationPickerTile(
                                          label: s.toCity,
                                          value: s.cityName(_toCity),
                                          icon: Icons.location_on_rounded,
                                          onTap: () => _pickCity(isOrigin: false),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _LocationPickerTile(
                                          label: s.departure,
                                          value: AppFormatters.dateCompact(_departureDate),
                                          icon: Icons.calendar_today_rounded,
                                          onTap: () => _pickDate(isReturn: false),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _isRoundTrip
                                            ? _LocationPickerTile(
                                                label: s.returnLabel,
                                                value: AppFormatters.dateCompact(
                                                  _returnDate ?? _departureDate,
                                                ),
                                                icon: Icons.event_repeat_rounded,
                                                onTap: () => _pickDate(isReturn: true),
                                              )
                                            : _PassengersPickerTile(
                                                passengers: _passengers,
                                                onTap: () => setState(() {
                                                  _passengers =
                                                      _passengers >= 6 ? 1 : _passengers + 1;
                                                }),
                                              ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    _QuickRouteChip(
                                      label: '${s.cityName('Mardan')} → ${s.cityName('Peshawar')}',
                                      onTap: () {
                                        setState(() {
                                          _fromCity = 'Mardan';
                                          _toCity = 'Peshawar';
                                        });
                                        _searchBuses();
                                      },
                                    ),
                                    _QuickRouteChip(
                                      label: '${s.cityName('Mardan')} → ${s.cityName('Islamabad')}',
                                      onTap: () {
                                        setState(() {
                                          _fromCity = 'Mardan';
                                          _toCity = 'Islamabad';
                                        });
                                        _searchBuses();
                                      },
                                    ),
                                    _QuickRouteChip(
                                      label: '${s.cityName('Mardan')} → ${s.cityName('Swat')}',
                                      onTap: () {
                                        setState(() {
                                          _fromCity = 'Mardan';
                                          _toCity = 'Swat';
                                        });
                                        _searchBuses();
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                AppPrimaryButton(
                                  label: _searchMode == 'car'
                                      ? s.findCars
                                      : s.searchBuses,
                                  icon: Icons.search_rounded,
                                  onPressed: _executePrimarySearch,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              sliver: SliverToBoxAdapter(
                child: ResponsiveCenter(
                  maxWidth: 1080,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Travel Categories'),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cols = constraints.maxWidth >= 380 ? 4 : 2;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 4,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              mainAxisExtent: 104,
                            ),
                            itemBuilder: (context, idx) {
                              final items = [
                                (
                                  Icons.airline_seat_flat_rounded,
                                  'Sleeper Buses',
                                  AppColors.primaryNavy,
                                  () => _searchBuses(busType: 'Sleeper'),
                                ),
                                (
                                  Icons.directions_bus_filled_rounded,
                                  'Luxury Buses',
                                  AppColors.royalBlue,
                                  () => _searchBuses(busType: 'Luxury'),
                                ),
                                (
                                  Icons.commute_rounded,
                                  'Standard Buses',
                                  const Color(0xFF0F766E),
                                  () => _searchBuses(busType: 'Standard'),
                                ),
                                (
                                  Icons.directions_car_filled_rounded,
                                  'Car Rentals',
                                  const Color(0xFFD97706),
                                  () => Navigator.of(context).pushNamed(AppRoutes.carSearch),
                                ),
                              ];
                              final item = items[idx];
                              return _CategoryCard(
                                icon: item.$1,
                                label: item.$2,
                                color: item.$3,
                                onTap: item.$4,
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF10243A), Color(0xFF1E40AF)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final compact = constraints.maxWidth < 360;
                            final copy = Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldenAccent,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'NORTHERN CORRIDOR',
                                    style: TextStyle(
                                      color: AppColors.primaryNavy,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Overnight Sleeper & SUV Packages',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Transparent PKR rates with zero hidden terminal fees.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            );
                            final cta = ElevatedButton(
                              onPressed: () =>
                                  Navigator.of(context).pushNamed(AppRoutes.carSearch),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.goldenAccent,
                                foregroundColor: AppColors.primaryNavy,
                                minimumSize: const Size(96, 42),
                              ),
                              child: const Text('Explore'),
                            );

                            if (compact) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [copy, const SizedBox(height: 12), cta],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: copy),
                                const SizedBox(width: 12),
                                cta,
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SectionHeader(title: 'Popular Destinations'),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 156,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _DestinationCard(
                              city: 'Islamabad',
                              subtitle: 'Margalla Corridor • From PKR 1,450',
                              image: 'assets/images/destination_islamabad.jpg',
                              onTap: () {
                                setState(() => _toCity = 'Islamabad');
                                _searchBuses();
                              },
                            ),
                            const SizedBox(width: 14),
                            _DestinationCard(
                              city: 'Lahore',
                              subtitle: 'Motorway Express • From PKR 2,650',
                              image: 'assets/images/destination_lahore.jpg',
                              onTap: () {
                                setState(() => _toCity = 'Lahore');
                                _searchBuses();
                              },
                            ),
                            const SizedBox(width: 14),
                            _DestinationCard(
                              city: 'Swat',
                              subtitle: 'Alpine Valley • From PKR 1,600',
                              image: 'assets/images/destination_swat.jpg',
                              onTap: () {
                                setState(() => _toCity = 'Swat');
                                _searchBuses();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SectionHeader(
                        title: 'Recommended Buses',
                        actionText: 'See All',
                        onAction: () => _searchBuses(),
                      ),
                      const SizedBox(height: 10),
                      if (_loading)
                        const ShimmerCardList(count: 2, height: 156)
                      else if (_error != null)
                        ErrorStateView(message: _error!, onRetry: _loadDashboard)
                      else
                        SizedBox(
                          height: 244,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _featuredSchedules.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (context, idx) {
                              final s = _featuredSchedules[idx];
                              return _FeaturedBusCard(
                                schedule: s,
                                apiBase: apiBase,
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.busDetails,
                                  arguments: s.id,
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 24),
                      SectionHeader(
                        title: 'Premium Cars for Travel',
                        actionText: 'Browse Cars',
                        onAction: () => Navigator.of(context).pushNamed(AppRoutes.carSearch),
                      ),
                      const SizedBox(height: 10),
                      if (!_loading && _error == null)
                        SizedBox(
                          height: 238,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _featuredCars.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (context, idx) {
                              final car = _featuredCars[idx];
                              return _FeaturedCarCard(
                                car: car,
                                apiBase: apiBase,
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.carDetails,
                                  arguments: car.id,
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickRouteChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickRouteChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.royalBlue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.royalBlue,
          ),
        ),
      ),
    );
  }
}

class _PassengersPickerTile extends StatelessWidget {
  final int passengers;
  final VoidCallback onTap;

  const _PassengersPickerTile({required this.passengers, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            const Icon(Icons.people_outline_rounded, size: 18, color: AppColors.royalBlue),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Passengers',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  Text(
                    '$passengers Seat${passengers > 1 ? 's' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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

class _LocationPickerTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _LocationPickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.royalBlue),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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

class _CategoryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  final String city;
  final String subtitle;
  final String image;
  final VoidCallback onTap;

  const _DestinationCard({
    required this.city,
    required this.subtitle,
    required this.image,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 236,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(image, fit: BoxFit.cover),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.82)],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    city,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11),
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

class _FeaturedBusCard extends StatelessWidget {
  final BusScheduleModel schedule;
  final String apiBase;
  final VoidCallback onTap;

  const _FeaturedBusCard({
    required this.schedule,
    required this.apiBase,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 256,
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
                    width: 256,
                    height: 118,
                    borderRadius: BorderRadius.zero,
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryNavy.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        schedule.bus.busType,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${schedule.route.originCity} → ${schedule.route.destinationCity}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            schedule.bus.company?.name ?? schedule.bus.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              AppFormatters.pkr(schedule.startingPricePkr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.royalBlue,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: AppColors.goldenAccent, size: 16),
                              const SizedBox(width: 2),
                              Text(
                                schedule.bus.rating.toStringAsFixed(1),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                            ],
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
      ),
    );
  }
}

class _FeaturedCarCard extends StatelessWidget {
  final CarModel car;
  final String apiBase;
  final VoidCallback onTap;

  const _FeaturedCarCard({
    required this.car,
    required this.apiBase,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 244,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppVehicleImage(
                imageRef: car.primaryImage,
                apiBaseUrl: apiBase,
                width: 244,
                height: 118,
                borderRadius: BorderRadius.zero,
                fallbackIcon: Icons.directions_car_rounded,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            car.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${car.category} • ${car.transmission} • ${car.city}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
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
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: AppColors.goldenAccent, size: 16),
                              Text(
                                car.rating.toStringAsFixed(1),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                            ],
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
      ),
    );
  }
}
