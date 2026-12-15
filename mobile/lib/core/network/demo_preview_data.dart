import 'package:dio/dio.dart';

/// Local design-preview fallback used ONLY when the user explicitly signs in
/// with the demo credentials while the backend server is unreachable on device.
class DemoPreviewService {
  static const String offlineToken = 'demo_offline_preview_token';

  static bool isDemoCredentials(String identifier, String password) {
    final id = identifier.trim().toLowerCase();
    return (id == 'demo@caradda.pk' || id == '+923001234567') && password == 'Demo@12345';
  }

  final Map<String, dynamic> _user = {
    '_id': 'demo_user_1',
    'fullName': 'Farman Khan (Demo)',
    'email': 'demo@caradda.pk',
    'phone': '+923001234567',
    'role': 'customer',
    'city': 'Peshawar',
    'avatarUrl': '',
    'cnicLast4': '4821',
    'savedPaymentMethods': [
      {
        '_id': 'pm_1',
        'type': 'cash_counter',
        'label': 'Cash at Terminal / Pickup',
        'maskedIdentifier': 'Pay in PKR',
        'isDefault': true,
      },
      {
        '_id': 'pm_2',
        'type': 'easypaisa',
        'label': 'Easypaisa Wallet',
        'maskedIdentifier': '0300-***4567',
        'isDefault': false,
      },
    ],
  };

  late final List<Map<String, dynamic>> _buses = [
    {
      '_id': 'bus_sleeper_1',
      'name': 'Karakoram Night Sleeper 700',
      'registrationNumber': 'PES-SLP-2026',
      'busType': 'Sleeper',
      'layoutType': 'sleeper_2x1',
      'totalSeats': 24,
      'amenities': ['Wi-Fi', 'AC', 'Charging', 'Blanket', 'Food', 'Entertainment'],
      'primaryImage': 'asset:sleeper_bus',
      'images': ['asset:sleeper_bus', 'asset:luxury_coach'],
      'description':
          'Full-flat upper & lower sleeper berths with privacy curtains, USB-C power, warm blankets, and dinner box.',
      'cancellationPolicy':
          'Free cancellation up to 12 hours before departure. 50% refund between 12 and 4 hours.',
      'rating': 4.9,
      'reviewCount': 42,
      'company': {
        '_id': 'comp_khs',
        'name': 'Khyber Horizon Sleeper (Demo)',
        'code': 'KHS',
        'rating': 4.9,
      },
    },
    {
      '_id': 'bus_luxury_1',
      'name': 'Royal Business Class Cruiser',
      'registrationNumber': 'ISB-LUX-4012',
      'busType': 'Luxury',
      'layoutType': 'luxury_2x1',
      'totalSeats': 30,
      'amenities': ['Wi-Fi', 'AC', 'Charging', 'Food', 'Entertainment'],
      'primaryImage': 'asset:luxury_coach',
      'images': ['asset:luxury_coach', 'asset:sleeper_bus'],
      'description':
          '2x1 wide leather recliners with calf support, 4G Wi-Fi, seatback screens, and refreshments.',
      'cancellationPolicy':
          'Free cancellation up to 12 hours before departure. 50% refund between 12 and 4 hours.',
      'rating': 4.8,
      'reviewCount': 31,
      'company': {
        '_id': 'comp_rkc',
        'name': 'Royal Karakoram Coaches (Demo)',
        'code': 'RKC',
        'rating': 4.8,
      },
    },
    {
      '_id': 'bus_exec_1',
      'name': 'Indus Executive Motorway Liner',
      'registrationNumber': 'LHR-EXC-8820',
      'busType': 'Executive',
      'layoutType': 'luxury_2x1',
      'totalSeats': 33,
      'amenities': ['Wi-Fi', 'AC', 'Charging', 'Food'],
      'primaryImage': 'asset:luxury_coach',
      'images': ['asset:luxury_coach', 'asset:standard_bus'],
      'description': 'Motorway express coach with ergonomic legroom and dedicated luggage bays.',
      'cancellationPolicy':
          'Free cancellation up to 12 hours before departure. 50% refund between 12 and 4 hours.',
      'rating': 4.7,
      'reviewCount': 24,
      'company': {
        '_id': 'comp_iee',
        'name': 'Indus Executive Express (Demo)',
        'code': 'IEE',
        'rating': 4.7,
      },
    },
    {
      '_id': 'bus_std_1',
      'name': 'Swat Valley Express Standard',
      'registrationNumber': 'SWT-STD-5510',
      'busType': 'Standard',
      'layoutType': 'standard_2x2',
      'totalSeats': 40,
      'amenities': ['AC', 'Charging', 'Wi-Fi'],
      'primaryImage': 'asset:standard_bus',
      'images': ['asset:standard_bus'],
      'description': 'Reliable climate-controlled intercity coach for daytime travel.',
      'cancellationPolicy':
          'Free cancellation up to 12 hours before departure. 50% refund between 12 and 4 hours.',
      'rating': 4.5,
      'reviewCount': 19,
      'company': {
        '_id': 'comp_sat',
        'name': 'Swat Alpine Transit (Demo)',
        'code': 'SAT',
        'rating': 4.6,
      },
    },
  ];

  late final List<Map<String, dynamic>> _schedules = _buildSchedules();
  final Map<String, List<Map<String, dynamic>>> _seatCache = {};

  List<Map<String, dynamic>> _buildSchedules() {
    final now = DateTime.now();
    DateTime atHour(int days, int hour) =>
        DateTime(now.year, now.month, now.day + days, hour, 0);

    return [
      {
        '_id': 'sched_1',
        'bus': _buses[1],
        'route': {
          '_id': 'route_pes_isb',
          'originCity': 'Peshawar',
          'destinationCity': 'Islamabad',
          'originTerminal': 'Peshawar Ring Road Terminal',
          'destinationTerminal': 'Faizabad / M-1 Interchange Terminal',
          'distanceKm': 185,
          'estimatedDurationMinutes': 150,
        },
        'departureTime': atHour(1, 14).toIso8601String(),
        'arrivalTime': atHour(1, 16).add(const Duration(minutes: 30)).toIso8601String(),
        'basePricePkr': 1950,
        'startingPricePkr': 1950,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 24,
        'totalSeats': 30,
        'isFeatured': true,
      },
      {
        '_id': 'sched_2',
        'bus': _buses[0],
        'route': {
          '_id': 'route_isb_lhr',
          'originCity': 'Islamabad',
          'destinationCity': 'Lahore',
          'originTerminal': 'Faizabad Executive Terminal',
          'destinationTerminal': 'Thokar Niaz Baig Motorway Terminal',
          'distanceKm': 375,
          'estimatedDurationMinutes': 270,
        },
        'departureTime': atHour(1, 22).toIso8601String(),
        'arrivalTime': atHour(2, 2).add(const Duration(minutes: 30)).toIso8601String(),
        'basePricePkr': 3400,
        'startingPricePkr': 3400,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 18,
        'totalSeats': 24,
        'isFeatured': true,
      },
      {
        '_id': 'sched_3',
        'bus': _buses[0],
        'route': {
          '_id': 'route_pes_lhr',
          'originCity': 'Peshawar',
          'destinationCity': 'Lahore',
          'originTerminal': 'Peshawar Ring Road Terminal',
          'destinationTerminal': 'Thokar Niaz Baig Motorway Terminal',
          'distanceKm': 490,
          'estimatedDurationMinutes': 360,
        },
        'departureTime': atHour(1, 21).toIso8601String(),
        'arrivalTime': atHour(2, 3).toIso8601String(),
        'basePricePkr': 4200,
        'startingPricePkr': 4200,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 20,
        'totalSeats': 24,
        'isFeatured': true,
      },
      {
        '_id': 'sched_4',
        'bus': _buses[3],
        'route': {
          '_id': 'route_pes_swt',
          'originCity': 'Peshawar',
          'destinationCity': 'Swat',
          'originTerminal': 'Peshawar General Bus Stand',
          'destinationTerminal': 'Mingora Swat Express Terminal',
          'distanceKm': 175,
          'estimatedDurationMinutes': 180,
        },
        'departureTime': atHour(1, 9).toIso8601String(),
        'arrivalTime': atHour(1, 12).toIso8601String(),
        'basePricePkr': 1600,
        'startingPricePkr': 1600,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 32,
        'totalSeats': 40,
        'isFeatured': true,
      },
      {
        '_id': 'sched_5',
        'bus': _buses[2],
        'route': {
          '_id': 'route_lhr_isb',
          'originCity': 'Lahore',
          'destinationCity': 'Islamabad',
          'originTerminal': 'Thokar Niaz Baig Motorway Terminal',
          'destinationTerminal': 'Faizabad Executive Terminal',
          'distanceKm': 375,
          'estimatedDurationMinutes': 270,
        },
        'departureTime': atHour(1, 11).toIso8601String(),
        'arrivalTime': atHour(1, 15).add(const Duration(minutes: 30)).toIso8601String(),
        'basePricePkr': 2750,
        'startingPricePkr': 2750,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 25,
        'totalSeats': 33,
        'isFeatured': true,
      },
    ];
  }

  final List<Map<String, dynamic>> _cars = [
    {
      '_id': 'car_1',
      'name': 'Suzuki Alto VXL AGS (Demo)',
      'brand': 'Suzuki',
      'model': 'Alto VXL',
      'year': 2025,
      'category': 'Economy',
      'transmission': 'Automatic',
      'fuelType': 'Petrol',
      'passengerCapacity': 4,
      'luggageCapacity': 2,
      'acAvailable': true,
      'pricePerDayPkr': 5500,
      'driverAvailable': true,
      'selfDriveEligible': true,
      'driverFeePerDayPkr': 2000,
      'city': 'Islamabad',
      'primaryImage': 'asset:economy_car',
      'images': ['asset:economy_car'],
      'includedServices': ['Air Conditioning', 'Comprehensive Insurance', '24/7 Roadside Support'],
      'specs': {'engine': '660cc', 'mileage': '20 km/l', 'color': 'Pearl White', 'doors': 4},
      'termsAndConditions':
          'Valid CNIC and driving license required for self-drive rentals. 24-hour cancellation available prior to pickup.',
      'rating': 4.6,
      'reviewCount': 14,
      'isFeatured': true,
    },
    {
      '_id': 'car_2',
      'name': 'Toyota Corolla Altis Grande (Demo)',
      'brand': 'Toyota',
      'model': 'Corolla Altis 1.8',
      'year': 2025,
      'category': 'Sedan',
      'transmission': 'Automatic',
      'fuelType': 'Petrol',
      'passengerCapacity': 5,
      'luggageCapacity': 3,
      'acAvailable': true,
      'pricePerDayPkr': 9500,
      'driverAvailable': true,
      'selfDriveEligible': true,
      'driverFeePerDayPkr': 2500,
      'city': 'Peshawar',
      'primaryImage': 'asset:sedan_car',
      'images': ['asset:sedan_car'],
      'includedServices': ['Dual-Zone Climate', 'Apple CarPlay / Android Auto', 'Chauffeur Option'],
      'specs': {'engine': '1800cc', 'mileage': '13 km/l', 'color': 'Metallic Silver', 'doors': 4},
      'termsAndConditions':
          'Valid CNIC and driving license required for self-drive rentals. Fuel and tolls borne by renter.',
      'rating': 4.8,
      'reviewCount': 22,
      'isFeatured': true,
    },
    {
      '_id': 'car_3',
      'name': 'Toyota Fortuner Sigma 4 (Demo)',
      'brand': 'Toyota',
      'model': 'Fortuner 2.8D',
      'year': 2025,
      'category': 'SUV',
      'transmission': 'Automatic',
      'fuelType': 'Diesel',
      'passengerCapacity': 7,
      'luggageCapacity': 5,
      'acAvailable': true,
      'pricePerDayPkr': 22000,
      'driverAvailable': true,
      'selfDriveEligible': false,
      'driverFeePerDayPkr': 3500,
      'city': 'Islamabad',
      'primaryImage': 'asset:luxury_suv',
      'images': ['asset:luxury_suv'],
      'includedServices': ['4x4 Mountain Ready', 'Experienced Highway Chauffeur', 'Rear AC Vents'],
      'specs': {'engine': '2800cc Turbo Diesel', 'mileage': '10 km/l', 'color': 'Midnight Navy', 'doors': 5},
      'termsAndConditions': 'Chauffeur-driven only for northern and motorway corridors.',
      'rating': 4.9,
      'reviewCount': 31,
      'isFeatured': true,
    },
    {
      '_id': 'car_4',
      'name': 'Honda Civic RS Turbo (Demo)',
      'brand': 'Honda',
      'model': 'Civic RS',
      'year': 2025,
      'category': 'Luxury',
      'transmission': 'Automatic',
      'fuelType': 'Petrol',
      'passengerCapacity': 5,
      'luggageCapacity': 3,
      'acAvailable': true,
      'pricePerDayPkr': 15500,
      'driverAvailable': true,
      'selfDriveEligible': true,
      'driverFeePerDayPkr': 3000,
      'city': 'Lahore',
      'primaryImage': 'asset:sedan_car',
      'images': ['asset:sedan_car', 'asset:luxury_suv'],
      'includedServices': ['Leather Interior', 'Executive Chauffeur Option', 'Motorway M-Tag Ready'],
      'specs': {'engine': '1500cc Turbo', 'mileage': '14 km/l', 'color': 'Obsidian Grey', 'doors': 4},
      'termsAndConditions': 'Valid CNIC and driving license required for self-drive.',
      'rating': 4.8,
      'reviewCount': 18,
      'isFeatured': true,
    },
    {
      '_id': 'car_5',
      'name': 'Toyota Hiace Grand Cabin (Demo)',
      'brand': 'Toyota',
      'model': 'Grand Cabin',
      'year': 2024,
      'category': 'Family',
      'transmission': 'Manual',
      'fuelType': 'Diesel',
      'passengerCapacity': 11,
      'luggageCapacity': 8,
      'acAvailable': true,
      'pricePerDayPkr': 14500,
      'driverAvailable': true,
      'selfDriveEligible': false,
      'driverFeePerDayPkr': 3000,
      'city': 'Swat',
      'primaryImage': 'asset:luxury_suv',
      'images': ['asset:luxury_suv'],
      'includedServices': ['11 Reclining Seats', 'Mountain Tour Driver', 'Roof Luggage Rack'],
      'specs': {'engine': '2700cc', 'mileage': '9 km/l', 'color': 'Pearl White', 'doors': 4},
      'termsAndConditions': 'Includes dedicated hill-route experienced driver.',
      'rating': 4.7,
      'reviewCount': 11,
      'isFeatured': false,
    },
  ];

  final List<Map<String, dynamic>> _busBookings = [];
  final List<Map<String, dynamic>> _carBookings = [];
  final List<Map<String, dynamic>> _favorites = [];
  final List<Map<String, dynamic>> _notifications = [
    {
      '_id': 'notif_1',
      'title': 'Design Preview Mode Active',
      'message':
          'Signed in with Demo Account (offline preview). All Pakistan routes, seat layouts, and car rentals are ready to inspect.',
      'category': 'system',
      'isRead': false,
      'createdAt': DateTime.now().toIso8601String(),
    },
    {
      '_id': 'notif_2',
      'title': 'Winter Northern Corridor Offer (Demo)',
      'message': 'Explore Peshawar ↔ Islamabad & Swat sleeper coaches with transparent PKR fares.',
      'category': 'promo',
      'isRead': false,
      'createdAt': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
    },
  ];

  List<Map<String, dynamic>> _getOrCreateSeats(Map<String, dynamic> sched) {
    final id = sched['_id'].toString();
    if (_seatCache.containsKey(id)) return _seatCache[id]!;

    final bus = sched['bus'] as Map<String, dynamic>;
    final basePrice = (sched['basePricePkr'] as num).toInt();
    final isSleeper = bus['busType'] == 'Sleeper' || bus['layoutType'] == 'sleeper_2x1';
    final seats = <Map<String, dynamic>>[];

    if (isSleeper) {
      for (final deck in ['lower', 'upper']) {
        final prefix = deck == 'lower' ? 'L' : 'U';
        for (var row = 1; row <= 6; row++) {
          seats.add({
            '_id': '${id}_$prefix${row}S',
            'seatNumber': '$prefix${row}S',
            'deck': deck,
            'seatType': 'single_sleeper',
            'row': row,
            'column': 1,
            'pricePkr': basePrice,
            'status': (row == 2 && deck == 'lower') ? 'booked' : 'available',
          });
          seats.add({
            '_id': '${id}_$prefix${row}D',
            'seatNumber': '$prefix${row}D',
            'deck': deck,
            'seatType': 'double_sleeper',
            'row': row,
            'column': 2,
            'pricePkr': (basePrice * 1.85).round(),
            'status': (row == 4 && deck == 'upper') ? 'booked' : 'available',
          });
        }
      }
    } else {
      final cols = bus['layoutType'] == 'luxury_2x1' ? ['A', 'B', 'C'] : ['A', 'B', 'C', 'D'];
      final totalRows = ((bus['totalSeats'] as num).toInt() / cols.length).ceil();
      for (var row = 1; row <= totalRows; row++) {
        for (var c = 0; c < cols.length; c++) {
          final isWin = c == 0 || c == cols.length - 1;
          seats.add({
            '_id': '${id}_$row${cols[c]}',
            'seatNumber': '$row${cols[c]}',
            'deck': 'lower',
            'seatType': isWin ? 'window' : 'aisle',
            'row': row,
            'column': c + 1,
            'pricePkr': basePrice,
            'status': (row == 2 && c == 0) || (row == 3 && c == 1) ? 'booked' : 'available',
          });
        }
      }
    }
    _seatCache[id] = seats;
    return seats;
  }

  Response<dynamic> handle(RequestOptions options) {
    final method = options.method.toUpperCase();
    final path = options.path;
    final query = options.queryParameters;

    Map<String, dynamic> ok(Map<String, dynamic> data, {int code = 200}) =>
        {'success': true, 'data': data};

    Response<dynamic> reply(Map<String, dynamic> body, {int statusCode = 200}) {
      return Response(requestOptions: options, statusCode: statusCode, data: body);
    }

    if (path == '/users/profile') {
      if (method == 'PUT' && options.data is Map) {
        final body = options.data as Map;
        if (body['fullName'] != null) _user['fullName'] = body['fullName'];
        if (body['phone'] != null) _user['phone'] = body['phone'];
        if (body['city'] != null) _user['city'] = body['city'];
      }
      return reply(ok({'user': _user}));
    }

    if (path == '/buses') {
      return reply(ok({'buses': _buses, 'schedules': _schedules}));
    }

    if (path == '/buses/search') {
      final origin = (query['originCity'] ?? '').toString().toLowerCase();
      final dest = (query['destinationCity'] ?? '').toString().toLowerCase();
      final busType = (query['busType'] ?? 'All').toString().toLowerCase();

      var list = _schedules.where((s) {
        final r = s['route'] as Map<String, dynamic>;
        final b = s['bus'] as Map<String, dynamic>;
        final matchOrigin = origin.isEmpty || r['originCity'].toString().toLowerCase() == origin;
        final matchDest = dest.isEmpty || r['destinationCity'].toString().toLowerCase() == dest;
        final matchType = busType == 'all' || b['busType'].toString().toLowerCase() == busType;
        return matchOrigin && matchDest && matchType;
      }).toList();

      if (list.isEmpty) list = List.of(_schedules);
      return reply(ok({'schedules': list, 'count': list.length}));
    }

    if (path.startsWith('/buses/') && path.endsWith('/seats')) {
      final id = path.split('/')[2];
      final sched = _schedules.firstWhere((s) => s['_id'] == id, orElse: () => _schedules.first);
      final seats = _getOrCreateSeats(sched);
      return reply(ok({
        'schedule': sched,
        'seats': seats,
        'availableCount': seats.where((s) => s['status'] == 'available').length,
      }));
    }

    if (path.startsWith('/buses/')) {
      final id = path.split('/')[2];
      final sched = _schedules.firstWhere(
        (s) => s['_id'] == id || s['bus']['_id'] == id,
        orElse: () => _schedules.first,
      );
      return reply(ok({
        'bus': sched['bus'],
        'selectedSchedule': sched,
        'schedules': [sched],
        'reviews': [
          {
            '_id': 'rev_1',
            'user': {'fullName': 'Saad Afridi'},
            'rating': 5,
            'title': 'Clean & punctual service',
            'comment': 'Very comfortable ride on the motorway with helpful staff.',
            'createdAt': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
          },
        ],
      }));
    }

    if (path == '/cars' || path == '/cars/search') {
      final city = (query['city'] ?? '').toString().toLowerCase();
      final cat = (query['category'] ?? 'All').toString().toLowerCase();
      final withDriver = query['withDriver'] == 'true';

      final list = _cars.where((c) {
        final matchCity = city.isEmpty || c['city'].toString().toLowerCase() == city;
        final matchCat = cat == 'all' || c['category'].toString().toLowerCase() == cat;
        final matchDriver = !withDriver || c['driverAvailable'] == true;
        return matchCity && matchCat && matchDriver;
      }).toList();

      return reply(ok({'cars': list, 'count': list.length}));
    }

    if (path.startsWith('/cars/')) {
      final id = path.split('/')[2];
      final car = _cars.firstWhere((c) => c['_id'] == id, orElse: () => _cars.first);
      return reply(ok({
        'car': car,
        'availableForSelectedDates': true,
        'reviews': [
          {
            '_id': 'rev_c1',
            'user': {'fullName': 'Hina Malik'},
            'rating': 5,
            'title': 'Spotless interior',
            'comment': 'Smooth ride and polite chauffeur for our family trip.',
            'createdAt': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
          },
        ],
      }));
    }

    if (path == '/bookings/bus' && method == 'POST') {
      final body = Map<String, dynamic>.from(options.data as Map);
      final sched = _schedules.firstWhere(
        (s) => s['_id'] == body['scheduleId'],
        orElse: () => _schedules.first,
      );
      final seatIds = (body['seatIds'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
      final seats = _getOrCreateSeats(sched);
      final chosen = seats.where((s) => seatIds.contains(s['_id'])).toList();
      for (final s in chosen) {
        s['status'] = 'booked';
      }
      final subtotal = chosen.fold<int>(0, (sum, s) => sum + (s['pricePkr'] as num).toInt());
      final tax = (subtotal * 0.05).round();
      const svc = 150;
      final total = subtotal + tax + svc;
      final paymentMethod = body['paymentMethod']?.toString() ?? 'cash_counter';
      final isCounter = paymentMethod == 'cash_counter';
      final code = 'BUS-DEMO-${100 + _busBookings.length + 1}';

      final booking = {
        '_id': 'b_bus_${_busBookings.length + 1}',
        'bookingCode': code,
        'schedule': sched,
        'seatNumbers': chosen.map((s) => s['seatNumber']).toList(),
        'passengers': body['passengers'] ?? [],
        'subtotalPkr': subtotal,
        'taxPkr': tax,
        'serviceChargePkr': svc,
        'totalPkr': total,
        'status': isCounter ? 'confirmed' : 'pending_payment',
        'paymentMethod': paymentMethod,
        'paymentStatus': isCounter ? 'pending_counter' : 'awaiting_gateway',
        'qrPayload': 'CARADDA|$code|$total',
        'createdAt': DateTime.now().toIso8601String(),
      };
      _busBookings.insert(0, booking);
      return reply(
        ok({
          'booking': booking,
          'payment': {
            'method': paymentMethod,
            'gatewayMessage': isCounter
                ? 'Demo Preview: Counter reservation created.'
                : 'Demo Preview: Gateway hold created (live merchant keys not active).',
          },
        }),
        statusCode: 201,
      );
    }

    if (path == '/bookings/car' && method == 'POST') {
      final body = Map<String, dynamic>.from(options.data as Map);
      final car = _cars.firstWhere((c) => c['_id'] == body['carId'], orElse: () => _cars.first);
      final pickup = DateTime.tryParse(body['pickupDate']?.toString() ?? '') ?? DateTime.now();
      final ret = DateTime.tryParse(body['returnDate']?.toString() ?? '') ?? pickup;
      final days = ret.difference(pickup).inDays < 1 ? 1 : ret.difference(pickup).inDays;
      final withDriver = body['withDriver'] == true;
      final base = (car['pricePerDayPkr'] as num).toInt() * days;
      final driver = withDriver ? (car['driverFeePerDayPkr'] as num).toInt() * days : 0;
      final tax = ((base + driver) * 0.05).round();
      const svc = 250;
      final total = base + driver + tax + svc;
      final paymentMethod = body['paymentMethod']?.toString() ?? 'cash_counter';
      final isCounter = paymentMethod == 'cash_counter';
      final code = 'CAR-DEMO-${200 + _carBookings.length + 1}';

      final booking = {
        '_id': 'b_car_${_carBookings.length + 1}',
        'bookingCode': code,
        'car': car,
        'pickupLocation': body['pickupLocation'],
        'destination': body['destination'],
        'pickupDate': pickup.toIso8601String(),
        'pickupTime': body['pickupTime'] ?? '09:00 AM',
        'returnDate': ret.toIso8601String(),
        'withDriver': withDriver,
        'daysCount': days,
        'basePricePkr': base,
        'driverFeePkr': driver,
        'taxPkr': tax,
        'serviceChargePkr': svc,
        'totalPkr': total,
        'status': isCounter ? 'confirmed' : 'pending_payment',
        'paymentMethod': paymentMethod,
        'paymentStatus': isCounter ? 'pending_counter' : 'awaiting_gateway',
        'qrPayload': 'CARADDA|$code|$total',
        'createdAt': DateTime.now().toIso8601String(),
      };
      _carBookings.insert(0, booking);
      return reply(
        ok({
          'booking': booking,
          'payment': {
            'method': paymentMethod,
            'gatewayMessage': isCounter
                ? 'Demo Preview: Car reservation confirmed.'
                : 'Demo Preview: Gateway hold created.',
          },
        }),
        statusCode: 201,
      );
    }

    if (path == '/bookings') {
      final tab = query['tab']?.toString();
      bool matchTab(Map<String, dynamic> b) {
        final st = b['status'];
        if (tab == 'upcoming') return st == 'confirmed' || st == 'pending_payment';
        if (tab == 'completed') return st == 'completed';
        if (tab == 'cancelled') return st == 'cancelled' || st == 'expired';
        return true;
      }

      return reply(ok({
        'busBookings': _busBookings.where(matchTab).toList(),
        'carBookings': _carBookings.where(matchTab).toList(),
      }));
    }

    if (path.startsWith('/bookings/car/') && path.endsWith('/cancel')) {
      final id = path.split('/')[3];
      for (final b in _carBookings) {
        if (b['_id'] == id) b['status'] = 'cancelled';
      }
      return reply(ok({'message': 'Cancelled'}));
    }

    if (path.startsWith('/bookings/') && path.endsWith('/cancel')) {
      final id = path.split('/')[2];
      for (final b in _busBookings) {
        if (b['_id'] == id) b['status'] = 'cancelled';
      }
      return reply(ok({'message': 'Cancelled'}));
    }

    if (path == '/favorites') {
      if (method == 'POST' && options.data is Map) {
        final body = options.data as Map;
        final type = body['targetType']?.toString() ?? 'Bus';
        final targetId = body['targetId']?.toString() ?? '';
        final target = type == 'Bus'
            ? _buses.firstWhere((b) => b['_id'] == targetId, orElse: () => _buses.first)
            : _cars.firstWhere((c) => c['_id'] == targetId, orElse: () => _cars.first);
        final fav = {
          '_id': 'fav_${DateTime.now().millisecondsSinceEpoch}',
          'targetType': type,
          'targetId': target,
        };
        _favorites.removeWhere((f) => f['targetId']['_id'] == target['_id']);
        _favorites.insert(0, fav);
        return reply(ok({'favorite': fav}), statusCode: 201);
      }
      return reply(ok({'favorites': _favorites}));
    }

    if (path.startsWith('/favorites/')) {
      final id = path.split('/')[2];
      _favorites.removeWhere((f) => f['_id'] == id || f['targetId']?['_id'] == id);
      return reply(ok({'message': 'Removed'}));
    }

    if (path == '/notifications') {
      return reply(ok({
        'notifications': _notifications,
        'unreadCount': _notifications.where((n) => n['isRead'] != true).length,
      }));
    }

    if (path == '/notifications/read-all') {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
      return reply(ok({'message': 'All read'}));
    }

    if (path.startsWith('/notifications/') && path.endsWith('/read')) {
      final id = path.split('/')[2];
      for (final n in _notifications) {
        if (n['_id'] == id) n['isRead'] = true;
      }
      return reply(ok({'message': 'Read'}));
    }

    return reply(ok({}));
  }
}
