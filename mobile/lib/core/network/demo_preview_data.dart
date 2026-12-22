import 'package:dio/dio.dart';

/// Local design-preview fallback used ONLY when the user explicitly signs in
/// with the demo credentials while the backend server is unreachable on device.
class DemoPreviewService {
  static const String offlineToken = 'demo_offline_preview_token';
  static const String offlineTokenManager = 'demo_offline_manager';
  static const String offlineTokenMonshi = 'demo_offline_monshi';
  static const String offlineTokenDriver = 'demo_offline_driver';

  static String? tokenForCredentials(String identifier, String password) {
    final id = identifier.trim().toLowerCase();
    if ((id == 'manager@mardanadda.pk' || id == '+923009876543') && password == 'Manager@12345') {
      return offlineTokenManager;
    }
    if ((id == 'monshi@mardanadda.pk' || id == '+923011122334') && password == 'Monshi@12345') {
      return offlineTokenMonshi;
    }
    if ((id == 'driver@mardanadda.pk' || id == '+923025566778') && password == 'Driver@12345') {
      return offlineTokenDriver;
    }
    return null;
  }

  static bool isDemoCredentials(String identifier, String password) {
    return tokenForCredentials(identifier, password) != null;
  }

  static bool isOfflineToken(String token) {
    return token == offlineToken ||
        token == offlineTokenManager ||
        token == offlineTokenMonshi ||
        token == offlineTokenDriver;
  }

  String _activeRole = 'manager';

  void setRoleFromToken(String token) {
    if (token == offlineTokenMonshi) {
      _activeRole = 'monshi';
    } else if (token == offlineTokenDriver) {
      _activeRole = 'driver';
    } else {
      _activeRole = 'manager';
    }
  }

  final List<Map<String, dynamic>> _staff = [
    {
      '_id': 'staff_manager_1',
      'fullName': 'حاجی فارمان اللہ (منیجر)',
      'email': 'manager@mardanadda.pk',
      'phone': '+923009876543',
      'role': 'manager',
      'city': 'Mardan',
      'licenseNumber': '',
      'isActive': true,
    },
    {
      '_id': 'staff_monshi_1',
      'fullName': 'بلال احمد (منشی)',
      'email': 'monshi@mardanadda.pk',
      'phone': '+923011122334',
      'role': 'monshi',
      'city': 'Mardan',
      'licenseNumber': '',
      'isActive': true,
    },
    {
      '_id': 'staff_driver_1',
      'fullName': 'گل رحمان (ڈرائیور)',
      'email': 'driver@mardanadda.pk',
      'phone': '+923025566778',
      'role': 'driver',
      'city': 'Mardan',
      'licenseNumber': 'KPK-MRD-77421',
      'assignedVehicle': 'PES-SLP-2026',
      'isActive': true,
    },
    {
      '_id': 'staff_driver_2',
      'fullName': 'کامران خان (ڈرائیور)',
      'email': 'driver2@mardanadda.pk',
      'phone': '+923034455667',
      'role': 'driver',
      'city': 'Mardan',
      'licenseNumber': 'KPK-MRD-88109',
      'assignedVehicle': 'SWT-STD-5510',
      'isActive': true,
    },
  ];

  Map<String, dynamic> get _user {
    final role = _activeRole;
    return _staff.firstWhere(
      (u) => u['role'] == role,
      orElse: () => _staff.first,
    );
  }

  final List<Map<String, dynamic>> _expenses = [
    {
      '_id': 'exp_1',
      'driver': {'_id': 'staff_driver_1', 'fullName': 'گل رحمان (ڈرائیور)', 'phone': '+923025566778'},
      'schedule': {
        '_id': 'sched_1',
        'route': {'originCity': 'Mardan', 'destinationCity': 'Peshawar'},
        'bus': {'registrationNumber': 'PES-SLP-2026'},
      },
      'vehicleLabel': 'PES-SLP-2026',
      'category': 'fuel',
      'amountPkr': 8500,
      'notes': 'ڈیزل مردان پمپ سے بھرایا گیا',
      'status': 'approved',
      'createdAt': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
    },
    {
      '_id': 'exp_2',
      'driver': {'_id': 'staff_driver_1', 'fullName': 'گل رحمان (ڈرائیور)', 'phone': '+923025566778'},
      'schedule': {
        '_id': 'sched_1',
        'route': {'originCity': 'Mardan', 'destinationCity': 'Islamabad'},
        'bus': {'registrationNumber': 'PES-SLP-2026'},
      },
      'vehicleLabel': 'PES-SLP-2026',
      'category': 'toll',
      'amountPkr': 650,
      'notes': 'موٹروے ایم ون ٹول ٹیکس',
      'status': 'pending',
      'createdAt': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
    },
  ];

  final List<Map<String, dynamic>> _closings = [];
  final Map<String, Map<String, dynamic>> _settlements = {};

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
        'driver': {'_id': 'staff_driver_1', 'fullName': 'گل رحمان (ڈرائیور)', 'phone': '+923025566778'},
        'queueNumber': 1,
        'addaCommissionPkr': 300,
        'status': 'scheduled',
        'route': {
          '_id': 'route_mrd_pes',
          'originCity': 'Mardan',
          'destinationCity': 'Peshawar',
          'originTerminal': 'Mardan General Bus Adda',
          'destinationTerminal': 'Peshawar Ring Road Terminal',
          'distanceKm': 65,
          'estimatedDurationMinutes': 75,
        },
        'departureTime': atHour(0, 14).toIso8601String(),
        'arrivalTime': atHour(0, 15).add(const Duration(minutes: 15)).toIso8601String(),
        'basePricePkr': 950,
        'startingPricePkr': 950,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 24,
        'totalSeats': 30,
        'bookedSeats': 6,
        'isFeatured': true,
      },
      {
        '_id': 'sched_2',
        'bus': _buses[0],
        'driver': {'_id': 'staff_driver_1', 'fullName': 'گل رحمان (ڈرائیور)', 'phone': '+923025566778'},
        'queueNumber': 2,
        'addaCommissionPkr': 500,
        'status': 'boarding',
        'route': {
          '_id': 'route_mrd_isb',
          'originCity': 'Mardan',
          'destinationCity': 'Islamabad',
          'originTerminal': 'Mardan General Bus Adda',
          'destinationTerminal': 'Faizabad Terminal Islamabad',
          'distanceKm': 135,
          'estimatedDurationMinutes': 120,
        },
        'departureTime': atHour(0, 16).toIso8601String(),
        'arrivalTime': atHour(0, 18).toIso8601String(),
        'basePricePkr': 1450,
        'startingPricePkr': 1450,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 18,
        'totalSeats': 24,
        'bookedSeats': 6,
        'isFeatured': true,
      },
      {
        '_id': 'sched_3',
        'bus': _buses[3],
        'driver': {'_id': 'staff_driver_2', 'fullName': 'کامران خان (ڈرائیور)', 'phone': '+923034455667'},
        'queueNumber': 3,
        'addaCommissionPkr': 300,
        'status': 'scheduled',
        'route': {
          '_id': 'route_mrd_swt',
          'originCity': 'Mardan',
          'destinationCity': 'Swat',
          'originTerminal': 'Mardan General Bus Adda',
          'destinationTerminal': 'Mingora Swat Terminal',
          'distanceKm': 115,
          'estimatedDurationMinutes': 135,
        },
        'departureTime': atHour(1, 9).toIso8601String(),
        'arrivalTime': atHour(1, 11).add(const Duration(minutes: 15)).toIso8601String(),
        'basePricePkr': 1100,
        'startingPricePkr': 1100,
        'taxRate': 0.05,
        'serviceChargePkr': 150,
        'availableSeats': 32,
        'totalSeats': 40,
        'bookedSeats': 8,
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

    // Mardan Adda Management Offline Demo Endpoints
    if (path == '/management/dashboard') {
      final totalRev = _busBookings
          .where((b) => b['status'] != 'cancelled')
          .fold<int>(0, (s, b) => s + ((b['totalPkr'] as num?)?.toInt() ?? 0));
      final totalExp = _expenses
          .where((e) => e['status'] != 'rejected')
          .fold<int>(0, (s, e) => s + ((e['amountPkr'] as num?)?.toInt() ?? 0));
      final totalComm = _schedules
          .fold<int>(0, (s, sch) => s + ((sch['addaCommissionPkr'] as num?)?.toInt() ?? 300));
      return reply(ok({
        'summary': {
          'totalRevenuePkr': totalRev,
          'totalCommissionPkr': totalComm,
          'totalExpensesPkr': totalExp,
          'netRevenuePkr': totalRev - totalExp,
          'activeBuses': _buses.length,
          'activeCars': _cars.length,
          'activeRoutes': _schedules.length,
          'totalSchedules': _schedules.length,
          'totalBookings': _busBookings.length + _carBookings.length,
          'pendingExpensesCount': _expenses.where((e) => e['status'] == 'pending').length,
          'staffCounts': {
            'manager': _staff.where((u) => u['role'] == 'manager' && u['isActive'] == true).length,
            'monshi': _staff.where((u) => u['role'] == 'monshi' && u['isActive'] == true).length,
            'driver': _staff.where((u) => u['role'] == 'driver' && u['isActive'] == true).length,
          },
        },
        'schedules': _schedules,
        'recentBusBookings': _busBookings,
        'recentExpenses': _expenses,
      }));
    }

    if (path == '/management/staff') {
      if (method == 'POST' && options.data is Map) {
        final body = Map<String, dynamic>.from(options.data as Map);
        final u = {
          '_id': 'staff_${DateTime.now().millisecondsSinceEpoch}',
          'fullName': body['fullName'] ?? 'Staff',
          'email': body['email'] ?? '',
          'phone': body['phone'] ?? '',
          'role': body['role'] ?? 'driver',
          'city': body['city'] ?? 'Mardan',
          'licenseNumber': body['licenseNumber'] ?? '',
          'isActive': true,
        };
        _staff.insert(0, u);
        return reply(ok({'user': u}), statusCode: 201);
      }
      return reply(ok({'staff': _staff}));
    }

    if (path.startsWith('/management/staff/') && path.endsWith('/toggle')) {
      final id = path.split('/')[3];
      for (final u in _staff) {
        if (u['_id'] == id) u['isActive'] = !(u['isActive'] == true);
      }
      return reply(ok({'message': 'Toggled'}));
    }

    if (path == '/management/fleet') {
      final routes = _schedules.map((s) => s['route'] as Map<String, dynamic>).toList();
      final drivers = _staff.where((u) => u['role'] == 'driver' && u['isActive'] == true).toList();
      return reply(ok({
        'buses': _buses,
        'routes': routes,
        'cars': _cars,
        'drivers': drivers,
      }));
    }

    if (path == '/management/buses' && method == 'POST') {
      final body = Map<String, dynamic>.from(options.data as Map);
      final bus = {
        '_id': 'bus_${DateTime.now().millisecondsSinceEpoch}',
        'name': body['name'] ?? 'Mardan Coach',
        'registrationNumber': body['registrationNumber'] ?? 'MRD-9901',
        'busType': body['busType'] ?? 'Standard',
        'layoutType': 'standard_2x2',
        'totalSeats': body['totalSeats'] ?? 30,
        'amenities': ['AC', 'Charging'],
        'primaryImage': 'asset:standard_bus',
        'images': ['asset:standard_bus'],
      };
      _buses.insert(0, bus);
      return reply(ok({'bus': bus}), statusCode: 201);
    }

    if (path == '/management/schedules') {
      if (method == 'POST' && options.data is Map) {
        final body = Map<String, dynamic>.from(options.data as Map);
        final bus = _buses.firstWhere((b) => b['_id'] == body['busId'], orElse: () => _buses.first);
        final route = _schedules
            .map((s) => s['route'] as Map<String, dynamic>)
            .firstWhere((r) => r['_id'] == body['routeId'], orElse: () => _schedules.first['route']);
        final sch = {
          '_id': 'sched_${DateTime.now().millisecondsSinceEpoch}',
          'bus': bus,
          'route': route,
          'driver': _staff.firstWhere((u) => u['_id'] == body['driverId'], orElse: () => _staff[2]),
          'queueNumber': _schedules.length + 1,
          'addaCommissionPkr': body['addaCommissionPkr'] ?? 300,
          'status': 'scheduled',
          'departureTime': DateTime.now().add(const Duration(hours: 2)).toIso8601String(),
          'arrivalTime': DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
          'basePricePkr': body['basePricePkr'] ?? 1200,
          'startingPricePkr': body['basePricePkr'] ?? 1200,
          'availableSeats': bus['totalSeats'] ?? 30,
          'totalSeats': bus['totalSeats'] ?? 30,
          'bookedSeats': 0,
        };
        _schedules.insert(0, sch);
        return reply(ok({'schedule': sch}), statusCode: 201);
      }
      final q = (query['search'] ?? '').toString().toLowerCase();
      final statusFilter = (query['status'] ?? 'all').toString();
      final list = _schedules.where((s) {
        final matchSt = statusFilter == 'all' || s['status'] == statusFilter;
        final text = '${s['queueNumber']} ${s['bus']['name']} ${s['bus']['registrationNumber']} ${s['route']['originCity']} ${s['route']['destinationCity']}'.toLowerCase();
        return matchSt && (q.isEmpty || text.contains(q));
      }).toList();
      return reply(ok({'schedules': list}));
    }

    if (path.startsWith('/management/schedules/') && path.endsWith('/status')) {
      final id = path.split('/')[3];
      final status = (options.data as Map)['status']?.toString();
      for (final s in _schedules) {
        if (s['_id'] == id && status != null) s['status'] = status;
      }
      return reply(ok({'message': 'Updated'}));
    }

    if (path == '/management/bookings') {
      return reply(ok({'busBookings': _busBookings, 'carBookings': _carBookings}));
    }

    if (path.startsWith('/management/bookings/') && path.endsWith('/settle')) {
      final id = path.split('/')[3];
      for (final b in _busBookings) {
        if (b['_id'] == id) {
          b['paymentStatus'] = 'paid';
          b['status'] = 'confirmed';
        }
      }
      for (final c in _carBookings) {
        if (c['_id'] == id) {
          c['paymentStatus'] = 'paid';
          c['status'] = 'confirmed';
        }
      }
      return reply(ok({'message': 'Settled'}));
    }

    if (path == '/management/driver/trips') {
      return reply(ok({'trips': _schedules}));
    }

    if (path.startsWith('/management/driver/trips/') && path.endsWith('/manifest')) {
      return reply(ok({
        'passengers': [
          {
            'bookingId': 'demo_b1',
            'bookingCode': 'BUS-MRD-101',
            'seatNumber': '1A',
            'name': 'طارق محمود',
            'phone': '+923001119988',
            'gender': 'Male',
            'paymentStatus': 'paid',
            'totalPkr': 950,
          },
          {
            'bookingId': 'demo_b2',
            'bookingCode': 'BUS-MRD-102',
            'seatNumber': '2A',
            'name': 'زاہد خان',
            'phone': '+923002229988',
            'gender': 'Male',
            'paymentStatus': 'pending_counter',
            'totalPkr': 950,
          },
        ],
        'bookingsCount': 2,
      }));
    }

    if (path == '/management/expenses') {
      if (method == 'POST' && options.data is Map) {
        final body = Map<String, dynamic>.from(options.data as Map);
        final exp = {
          '_id': 'exp_${DateTime.now().millisecondsSinceEpoch}',
          'driver': _user,
          'vehicleLabel': body['vehicleLabel'] ?? 'PES-SLP-2026',
          'category': body['category'] ?? 'fuel',
          'amountPkr': body['amountPkr'] ?? 1000,
          'notes': body['notes'] ?? '',
          'status': 'pending',
          'createdAt': DateTime.now().toIso8601String(),
        };
        _expenses.insert(0, exp);
        return reply(ok({'expense': exp}), statusCode: 201);
      }
      return reply(ok({'expenses': _expenses}));
    }

    if (path.startsWith('/management/expenses/') && path.endsWith('/status')) {
      final id = path.split('/')[3];
      final status = (options.data as Map)['status']?.toString();
      for (final e in _expenses) {
        if (e['_id'] == id && status != null) e['status'] = status;
      }
      return reply(ok({'message': 'Updated'}));
    }

    if (path == '/management/roznamcha') {
      final totalRev = _busBookings
          .where((b) => b['status'] != 'cancelled' && b['paymentStatus'] == 'paid')
          .fold<int>(0, (s, b) => s + ((b['totalPkr'] as num?)?.toInt() ?? 0));
      final approvedExp = _expenses
          .where((e) => e['status'] == 'approved')
          .fold<int>(0, (s, e) => s + ((e['amountPkr'] as num?)?.toInt() ?? 0));
      final comm = _schedules.fold<int>(0, (s, sch) => s + ((sch['addaCommissionPkr'] as num?)?.toInt() ?? 300));
      final dateKey = DateTime.now().toIso8601String().substring(0, 10);
      final net = totalRev - approvedExp;

      if (method == 'POST' && options.data is Map) {
        final body = options.data as Map;
        final counted = (body['cashCountedPkr'] as num?)?.toInt() ?? 0;
        final c = {
          '_id': 'roz_${DateTime.now().millisecondsSinceEpoch}',
          'dateKey': dateKey,
          'closedBy': _user,
          'totalCollectionPkr': totalRev,
          'addaCommissionPkr': comm,
          'approvedExpensesPkr': approvedExp,
          'netCashHandoverPkr': net,
          'cashCountedPkr': counted,
          'variancePkr': counted - net,
          'notes': body['notes'] ?? '',
          'status': 'submitted',
          'createdAt': DateTime.now().toIso8601String(),
        };
        _closings.insert(0, c);
        return reply(ok({'closing': c}), statusCode: 201);
      }

      return reply(ok({
        'liveSummary': {
          'dateKey': dateKey,
          'busRevenuePkr': totalRev,
          'carRevenuePkr': 0,
          'totalCollectionPkr': totalRev,
          'addaCommissionPkr': comm,
          'approvedExpensesPkr': approvedExp,
          'netCashHandoverPkr': net,
          'busBookingsCount': _busBookings.length,
          'carBookingsCount': _carBookings.length,
        },
        'closings': _closings,
      }));
    }

    if (path.startsWith('/management/roznamcha/') && path.endsWith('/verify')) {
      final id = path.split('/')[3];
      for (final c in _closings) {
        if (c['_id'] == id) {
          c['status'] = 'verified';
          c['verifiedBy'] = _user;
        }
      }
      return reply(ok({'message': 'Verified'}));
    }

    if (path == '/management/settlements') {
      if (method == 'POST' && options.data is Map) {
        final scheduleId = (options.data as Map)['scheduleId']?.toString() ?? '';
        _settlements[scheduleId] = {'status': 'settled'};
        return reply(ok({'settlement': {'status': 'settled'}}), statusCode: 201);
      }
      final list = _schedules.map((sch) {
        final id = sch['_id'].toString();
        final gross = ((sch['bookedSeats'] as num?)?.toInt() ?? 4) * ((sch['basePricePkr'] as num?)?.toInt() ?? 950);
        final comm = (sch['addaCommissionPkr'] as num?)?.toInt() ?? 300;
        const exp = 1500;
        return {
          '_id': id,
          'scheduleId': id,
          'queueNumber': sch['queueNumber'] ?? 1,
          'departureTime': sch['departureTime'],
          'scheduleStatus': sch['status'] ?? 'scheduled',
          'route': sch['route'],
          'bus': sch['bus'],
          'driver': sch['driver'] ?? _staff[2],
          'grossFarePkr': gross,
          'addaCommissionPkr': comm,
          'driverExpensesPkr': exp,
          'netDriverPayoutPkr': gross - comm - exp,
          'status': _settlements[id]?['status'] ?? 'pending',
          'notes': '',
        };
      }).toList();
      return reply(ok({'settlements': list}));
    }

    return reply(ok({}));
  }
}
