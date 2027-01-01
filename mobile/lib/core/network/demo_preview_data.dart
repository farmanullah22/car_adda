import 'dart:convert';
import 'package:dio/dio.dart';

/// Stateful in-memory offline simulation for Mardan Adda Management System.
/// Supports multi-Adda isolation, Bus Stands, Staff/Vehicle Approvals,
/// Queue/Bari conflict prevention, Driver Expenses, Roznamcha, Settlements,
/// RBAC Chat, Booking/Parchi flows, and SharedPreferences JSON persistence.
class DemoPreviewService {
  String currentUserId = 'demo-monshi-1';
  String currentRole = 'monshi';
  String currentAddaId = 'adda-mrd';
  String currentStandId = 'stand-mrd-main';

  static String? roleForDemoCredentials(String identifier, String password) {
    final id = identifier.trim().toLowerCase();
    final pass = password.trim();
    if ((id == 'manager@mardanadda.pk' || id == '+923001112233') && pass == 'Manager@12345') {
      return 'manager';
    }
    if ((id == 'monshi@mardanadda.pk' || id == '+923001112244') && pass == 'Monshi@12345') {
      return 'monshi';
    }
    if ((id == 'driver@mardanadda.pk' || id == '+923001112255') && pass == 'Driver@12345') {
      return 'driver';
    }
    if ((id == 'driver2@mardanadda.pk' || id == '+923001112266') && pass == 'Driver@12345') {
      return 'driver2';
    }
    if ((id == 'manager.psh@mardanadda.pk' || id == '+923005556677') && pass == 'Manager@12345') {
      return 'manager_psh';
    }
    return null;
  }

  static bool isDemoCredentials(String identifier, String password) {
    return roleForDemoCredentials(identifier, password) != null;
  }

  static bool isOfflineToken(String token) {
    return token.startsWith('offline-demo-jwt-') || token.startsWith('offline_demo_');
  }

  static String? tokenForCredentials(String identifier, String password) {
    final role = roleForDemoCredentials(identifier, password);
    if (role == null) return null;
    switch (role) {
      case 'manager':
        return 'offline-demo-jwt-demo-mgr-1';
      case 'manager_psh':
        return 'offline-demo-jwt-demo-mgr-psh';
      case 'driver':
        return 'offline-demo-jwt-demo-driver-1';
      case 'driver2':
        return 'offline-demo-jwt-demo-driver-2';
      case 'monshi':
      default:
        return 'offline-demo-jwt-demo-monshi-1';
    }
  }

  void setRoleFromToken(String token) {
    if (token.contains('demo-mgr-psh')) {
      setSessionForRole('manager_psh');
    } else if (token.contains('demo-mgr') || token.contains('manager')) {
      setSessionForRole('manager');
    } else if (token.contains('demo-driver-2') || token.contains('driver2')) {
      setSessionForRole('driver2');
    } else if (token.contains('demo-driver') || token.contains('driver')) {
      setSessionForRole('driver');
    } else {
      setSessionForRole('monshi');
    }
  }

  static String _pktDateKey([DateTime? dt]) {
    final pkt = (dt ?? DateTime.now()).toUtc().add(const Duration(hours: 5));
    final y = pkt.year.toString().padLeft(4, '0');
    final m = pkt.month.toString().padLeft(2, '0');
    final d = pkt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _pktMonthKey([DateTime? dt]) => _pktDateKey(dt).substring(0, 7);

  static String _pktTimeLabel([DateTime? dt]) {
    final pkt = (dt ?? DateTime.now()).toUtc().add(const Duration(hours: 5));
    final h = pkt.hour.toString().padLeft(2, '0');
    final m = pkt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  late List<Map<String, dynamic>> _addas;
  late List<Map<String, dynamic>> _stands;
  late List<Map<String, dynamic>> _staff;
  late List<Map<String, dynamic>> _buses;
  late List<Map<String, dynamic>> _routes;
  late List<Map<String, dynamic>> _schedules;
  late List<Map<String, dynamic>> _cars;
  late List<Map<String, dynamic>> _busBookings;
  late List<Map<String, dynamic>> _carBookings;
  late List<Map<String, dynamic>> _expenses;
  late List<Map<String, dynamic>> _closings;
  late List<Map<String, dynamic>> _settlements;
  late List<Map<String, dynamic>> _chatMessages;
  late List<Map<String, dynamic>> _activities;
  late List<Map<String, dynamic>> _notifications;

  int _seqCounter = 100;

  DemoPreviewService() {
    _seedInitialData();
  }

  void _seedInitialData() {
    final now = DateTime.now();
    final todayIso = _pktDateKey(now);

    _addas = [
      {
        '_id': 'adda-mrd',
        'name': 'Mardan General Adda',
        'code': 'MRD-001',
        'location': 'Nowshera Road Bypass',
        'city': 'Mardan',
        'contactNumber': '+92937860111',
        'address': 'Main GT Road Terminal, Mardan',
        'status': 'active',
        'currency': 'PKR',
      },
      {
        '_id': 'adda-psh',
        'name': 'Peshawar Ring Road Adda',
        'code': 'PSH-002',
        'location': 'Ring Road Kohat Chowk',
        'city': 'Peshawar',
        'contactNumber': '+92912560222',
        'address': 'Ring Road Terminal, Peshawar',
        'status': 'active',
        'currency': 'PKR',
      },
    ];

    _stands = [
      {
        '_id': 'stand-mrd-main',
        'adda': 'adda-mrd',
        'name': 'Mardan Main Coach Stand',
        'code': 'MRD-STN-01',
        'location': 'Bay 1-6, Main Gate',
        'description': 'Primary intercity coaches to Peshawar, Islamabad & Lahore',
        'status': 'active',
      },
      {
        '_id': 'stand-mrd-hiace',
        'adda': 'adda-mrd',
        'name': 'Swat & Dir Hiace Stand',
        'code': 'MRD-STN-02',
        'location': 'North Wing, Bay 7-12',
        'description': 'Fast Hiace & Coaster departures towards Swat, Buner & Malakand',
        'status': 'active',
      },
      {
        '_id': 'stand-psh-ring',
        'adda': 'adda-psh',
        'name': 'Peshawar Ring Gate Stand',
        'code': 'PSH-STN-01',
        'location': 'Gate 2, Ring Road',
        'description': 'Isolated Peshawar Adda stand',
        'status': 'active',
      },
    ];

    _staff = [
      {
        '_id': 'demo-superadmin',
        'fullName': 'Tariq Mehmood',
        'email': 'superadmin@mardanadda.pk',
        'phone': '+923009990000',
        'role': 'super_admin',
        'city': 'Mardan',
        'approvalStatus': 'approved',
        'isActive': true,
        'adda': null,
        'stand': null,
      },
      {
        '_id': 'demo-mgr-1',
        'fullName': 'Haji Farman Khan',
        'email': 'manager@mardanadda.pk',
        'phone': '+923001112233',
        'role': 'manager',
        'city': 'Mardan',
        'approvalStatus': 'approved',
        'isActive': true,
        'adda': 'adda-mrd',
        'stand': null,
      },
      {
        '_id': 'demo-monshi-1',
        'fullName': 'Ustad Gulzar Monshi',
        'email': 'monshi@mardanadda.pk',
        'phone': '+923001112244',
        'role': 'monshi',
        'city': 'Mardan',
        'approvalStatus': 'approved',
        'isActive': true,
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
      },
      {
        '_id': 'demo-driver-1',
        'fullName': 'Sheraz Khan Driver',
        'email': 'driver@mardanadda.pk',
        'phone': '+923001112255',
        'role': 'driver',
        'city': 'Mardan',
        'approvalStatus': 'approved',
        'licenseNumber': 'KPK-MRD-88412',
        'assignedVehicle': 'MNA-4420',
        'isActive': true,
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
      },
      {
        '_id': 'demo-driver-2',
        'fullName': 'Waheed Gul Driver',
        'email': 'driver2@mardanadda.pk',
        'phone': '+923001112266',
        'role': 'driver',
        'city': 'Mardan',
        'approvalStatus': 'approved',
        'licenseNumber': 'KPK-MRD-77103',
        'assignedVehicle': 'PSH-8821',
        'isActive': true,
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
      },
      {
        '_id': 'demo-driver-pending',
        'fullName': 'Javed Afridi (Pending)',
        'email': 'pending.driver@mardanadda.pk',
        'phone': '+923001112299',
        'role': 'driver',
        'city': 'Mardan',
        'approvalStatus': 'pending',
        'licenseNumber': 'KPK-MRD-90211',
        'assignedVehicle': 'MRD-9910',
        'isActive': true,
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
      },
      {
        '_id': 'demo-mgr-psh',
        'fullName': 'Sajjad Bangash',
        'email': 'manager.psh@mardanadda.pk',
        'phone': '+923005556677',
        'role': 'manager',
        'city': 'Peshawar',
        'approvalStatus': 'approved',
        'isActive': true,
        'adda': 'adda-psh',
        'stand': null,
      },
    ];

    const mardanCompany = {
      '_id': 'cmp-mrd',
      'name': 'Mardan Adda Express',
      'code': 'MRD',
      'rating': 4.8,
      'primaryCity': 'Mardan',
    };

    _buses = [
      {
        '_id': 'bus-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'ownerDriver': 'demo-driver-1',
        'company': mardanCompany,
        'name': 'Mardan Super Hiace #1',
        'registrationNumber': 'MNA-4420',
        'busType': 'Hiace',
        'vehicleModel': 'Toyota Hiace 2023',
        'totalSeats': 18,
        'amenities': ['AC', 'Wi-Fi', 'Charging Ports'],
        'description': 'Primary GT Road Express coach registered under Mardan Main Stand.',
        'approvalStatus': 'approved',
        'isActive': true,
        'imageGallery': ['asset:luxury_coach'],
      },
      {
        '_id': 'bus-2',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'ownerDriver': 'demo-driver-2',
        'company': mardanCompany,
        'name': 'Khyber Star Coaster',
        'registrationNumber': 'PSH-8821',
        'busType': 'Coaster',
        'vehicleModel': 'Yutong 2022',
        'totalSeats': 28,
        'amenities': ['AC', 'Refreshments'],
        'description': 'Swat & Mingora Coaster operating from North Wing Stand.',
        'approvalStatus': 'approved',
        'isActive': true,
        'imageGallery': ['asset:standard_bus'],
      },
      {
        '_id': 'bus-3',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'ownerDriver': null,
        'company': mardanCompany,
        'name': 'Abasin Executive Coach',
        'registrationNumber': 'ICT-9102',
        'busType': 'Executive',
        'vehicleModel': 'Daewoo BH116',
        'totalSeats': 36,
        'amenities': ['AC', 'Wi-Fi', 'LED TV', 'Blanket'],
        'description': 'Motorway M1 Executive service to Lahore.',
        'approvalStatus': 'approved',
        'isActive': true,
        'imageGallery': ['asset:executive_bus'],
      },
      {
        '_id': 'bus-4',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'ownerDriver': 'demo-driver-pending',
        'company': mardanCompany,
        'name': 'Takht-i-Bahi Grand Hiace',
        'registrationNumber': 'MRD-9910',
        'busType': 'Hiace',
        'vehicleModel': 'Toyota Hiace 2024',
        'totalSeats': 16,
        'amenities': ['AC'],
        'description': 'New driver vehicle waiting Manager verification.',
        'approvalStatus': 'pending',
        'isActive': true,
        'imageGallery': ['asset:sleeper_bus'],
      },
      {
        '_id': 'bus-psh-1',
        'adda': 'adda-psh',
        'stand': 'stand-psh-ring',
        'ownerDriver': null,
        'company': {'_id': 'cmp-psh', 'name': 'Peshawar Ring Coaches', 'code': 'PSH', 'rating': 4.7, 'primaryCity': 'Peshawar'},
        'name': 'Kohat Express Coach',
        'registrationNumber': 'PSH-3310',
        'busType': 'Luxury',
        'vehicleModel': 'Daewoo 2023',
        'totalSeats': 32,
        'amenities': ['AC', 'Wi-Fi'],
        'description': 'Isolated Peshawar Adda coach.',
        'approvalStatus': 'approved',
        'isActive': true,
        'imageGallery': ['asset:luxury_coach'],
      },
    ];

    _routes = [
      {
        '_id': 'route-mrd-isb',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'originCity': 'Mardan',
        'originTerminal': 'Mardan General Adda',
        'destinationCity': 'Islamabad',
        'destinationTerminal': 'Faizabad Adda',
        'distanceKm': 145,
        'estimatedDurationMinutes': 135,
        'baseFarePkr': 950,
        'isActive': true,
      },
      {
        '_id': 'route-mrd-psh',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'originCity': 'Mardan',
        'originTerminal': 'Mardan General Adda',
        'destinationCity': 'Peshawar',
        'destinationTerminal': 'Haji Camp Adda',
        'distanceKm': 62,
        'estimatedDurationMinutes': 75,
        'baseFarePkr': 450,
        'isActive': true,
      },
      {
        '_id': 'route-mrd-swt',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'originCity': 'Mardan',
        'originTerminal': 'Swat & Dir Hiace Stand',
        'destinationCity': 'Swat',
        'destinationTerminal': 'Mingora General Stand',
        'distanceKm': 130,
        'estimatedDurationMinutes': 160,
        'baseFarePkr': 850,
        'isActive': true,
      },
      {
        '_id': 'route-mrd-lhr',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'originCity': 'Mardan',
        'originTerminal': 'Mardan General Adda',
        'destinationCity': 'Lahore',
        'destinationTerminal': 'Thokar Niaz Baig',
        'distanceKm': 495,
        'estimatedDurationMinutes': 345,
        'baseFarePkr': 2600,
        'isActive': true,
      },
      {
        '_id': 'route-psh-lhr',
        'adda': 'adda-psh',
        'stand': 'stand-psh-ring',
        'originCity': 'Peshawar',
        'originTerminal': 'Ring Road Adda',
        'destinationCity': 'Lahore',
        'destinationTerminal': 'Babu Sabu Terminal',
        'distanceKm': 515,
        'estimatedDurationMinutes': 360,
        'baseFarePkr': 2900,
        'isActive': true,
      },
    ];

    _schedules = [
      {
        '_id': 'sch-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'bus': 'bus-1',
        'route': 'route-mrd-isb',
        'driver': 'demo-driver-1',
        'queueNumber': 1,
        'queueDateKey': todayIso,
        'addaCommissionPkr': 300,
        'departureTime': now.add(const Duration(minutes: 40)).toIso8601String(),
        'arrivalTime': now.add(const Duration(hours: 3)).toIso8601String(),
        'farePkr': 950,
        'status': 'boarding',
        'bookedSeatsList': ['1A', '1B', '2A'],
      },
      {
        '_id': 'sch-2',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'bus': 'bus-3',
        'route': 'route-mrd-lhr',
        'driver': 'demo-driver-1',
        'queueNumber': 2,
        'queueDateKey': todayIso,
        'addaCommissionPkr': 500,
        'departureTime': now.add(const Duration(hours: 2)).toIso8601String(),
        'arrivalTime': now.add(const Duration(hours: 8)).toIso8601String(),
        'farePkr': 2600,
        'status': 'scheduled',
        'bookedSeatsList': ['1A', '1C', '2B', '2C'],
      },
      {
        '_id': 'sch-3',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'bus': 'bus-2',
        'route': 'route-mrd-swt',
        'driver': 'demo-driver-2',
        'queueNumber': 1,
        'queueDateKey': todayIso,
        'addaCommissionPkr': 250,
        'departureTime': now.add(const Duration(hours: 3)).toIso8601String(),
        'arrivalTime': now.add(const Duration(hours: 5, minutes: 40)).toIso8601String(),
        'farePkr': 850,
        'status': 'scheduled',
        'bookedSeatsList': ['1A'],
      },
      {
        '_id': 'sch-4',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'bus': 'bus-1',
        'route': 'route-mrd-psh',
        'driver': 'demo-driver-1',
        'queueNumber': 4,
        'queueDateKey': todayIso,
        'addaCommissionPkr': 200,
        'departureTime': now.subtract(const Duration(hours: 5)).toIso8601String(),
        'arrivalTime': now.subtract(const Duration(hours: 3, minutes: 30)).toIso8601String(),
        'farePkr': 450,
        'status': 'completed',
        'bookedSeatsList': ['1A', '1B', '1C', '2A', '2B', '2C'],
      },
      {
        '_id': 'sch-psh-1',
        'adda': 'adda-psh',
        'stand': 'stand-psh-ring',
        'bus': 'bus-psh-1',
        'route': 'route-psh-lhr',
        'driver': null,
        'queueNumber': 1,
        'queueDateKey': todayIso,
        'addaCommissionPkr': 450,
        'departureTime': now.add(const Duration(hours: 1)).toIso8601String(),
        'arrivalTime': now.add(const Duration(hours: 7)).toIso8601String(),
        'farePkr': 2900,
        'status': 'boarding',
        'bookedSeatsList': ['1A', '1B'],
      },
    ];

    _cars = [
      {
        '_id': 'car-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'name': 'Toyota Corolla GLi 2023',
        'brand': 'Toyota',
        'model': 'Corolla GLi',
        'year': 2023,
        'category': 'Sedan',
        'city': 'Mardan',
        'seats': 5,
        'transmission': 'Automatic',
        'fuelType': 'Petrol',
        'dailyRatePkr': 6500,
        'withDriverDailyRatePkr': 8500,
        'imageUrl': 'asset:sedan_car',
        'rating': 4.8,
        'isAvailable': true,
        'description': 'Clean air-conditioned sedan ready at Mardan Main Stand.',
      },
      {
        '_id': 'car-2',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'name': 'Toyota Hiace Grand Cabin',
        'brand': 'Toyota',
        'model': 'Grand Cabin',
        'year': 2022,
        'category': 'Van',
        'city': 'Mardan',
        'seats': 12,
        'transmission': 'Manual',
        'fuelType': 'Diesel',
        'dailyRatePkr': 12000,
        'withDriverDailyRatePkr': 14500,
        'imageUrl': 'asset:grand_cabin',
        'rating': 4.9,
        'isAvailable': true,
        'description': 'Family & tourist charter Hiace for Swat & Islamabad trips.',
      },
      {
        '_id': 'car-3',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'name': 'Toyota Prado TZ Executive',
        'brand': 'Toyota',
        'model': 'Prado',
        'year': 2021,
        'category': 'SUV',
        'city': 'Mardan',
        'seats': 7,
        'transmission': 'Automatic',
        'fuelType': 'Petrol',
        'dailyRatePkr': 18500,
        'withDriverDailyRatePkr': 22000,
        'imageUrl': 'asset:luxury_suv',
        'rating': 4.9,
        'isAvailable': true,
        'description': 'Executive SUV with professional Adda driver option.',
      },
    ];

    _busBookings = [
      {
        '_id': 'bb-101',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'schedule': 'sch-1',
        'bookingReference': 'MRD-BUS-101',
        'seatNumbers': ['1A', '1B'],
        'passengers': [
          {'fullName': 'Kamran Khan', 'phone': '+923139001122', 'cnicLast4': '4412'},
          {'fullName': 'Salman Khan', 'phone': '+923139001123', 'cnicLast4': '4413'},
        ],
        'contactPhone': '+923139001122',
        'contactEmail': 'counter@mardanadda.pk',
        'totalPkr': 1900,
        'status': 'confirmed',
        'paymentStatus': 'paid',
        'createdAt': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
      {
        '_id': 'bb-102',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'schedule': 'sch-2',
        'bookingReference': 'MRD-BUS-102',
        'seatNumbers': ['1A'],
        'passengers': [
          {'fullName': 'Aslam Afridi', 'phone': '+923459908877', 'cnicLast4': '9910'},
        ],
        'contactPhone': '+923459908877',
        'contactEmail': 'counter@mardanadda.pk',
        'totalPkr': 2600,
        'status': 'confirmed',
        'paymentStatus': 'pending',
        'createdAt': now.subtract(const Duration(minutes: 45)).toIso8601String(),
      },
      {
        '_id': 'bb-103',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'schedule': 'sch-4',
        'bookingReference': 'MRD-BUS-103',
        'seatNumbers': ['1A', '1B', '1C', '2A', '2B', '2C'],
        'passengers': [
          {'fullName': 'Zainab Bibi', 'phone': '+923018877665', 'cnicLast4': '2211'},
        ],
        'contactPhone': '+923018877665',
        'contactEmail': 'counter@mardanadda.pk',
        'totalPkr': 2700,
        'status': 'confirmed',
        'paymentStatus': 'paid',
        'createdAt': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        '_id': 'bb-psh-1',
        'adda': 'adda-psh',
        'stand': 'stand-psh-ring',
        'schedule': 'sch-psh-1',
        'bookingReference': 'PSH-BUS-901',
        'seatNumbers': ['1A', '1B'],
        'passengers': [
          {'fullName': 'Nisar Khattak', 'phone': '+923339112200', 'cnicLast4': '5109'},
        ],
        'contactPhone': '+923339112200',
        'totalPkr': 5800,
        'status': 'confirmed',
        'paymentStatus': 'paid',
        'createdAt': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
    ];

    _carBookings = [
      {
        '_id': 'cb-201',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'car': 'car-1',
        'bookingReference': 'MRD-CAR-201',
        'driverOption': 'with_driver',
        'pickupCity': 'Mardan',
        'pickupLocation': 'Mardan General Adda',
        'totalDays': 1,
        'totalPkr': 8500,
        'status': 'confirmed',
        'paymentStatus': 'paid',
        'pickupDateTime': now.toIso8601String(),
        'dropoffDateTime': now.add(const Duration(days: 1)).toIso8601String(),
        'createdAt': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
      {
        '_id': 'cb-202',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'car': 'car-2',
        'bookingReference': 'MRD-CAR-202',
        'driverOption': 'with_driver',
        'pickupCity': 'Mardan',
        'pickupLocation': 'Swat & Dir Hiace Stand',
        'totalDays': 2,
        'totalPkr': 29000,
        'status': 'confirmed',
        'paymentStatus': 'pending',
        'pickupDateTime': now.add(const Duration(days: 1)).toIso8601String(),
        'dropoffDateTime': now.add(const Duration(days: 3)).toIso8601String(),
        'createdAt': now.subtract(const Duration(hours: 1)).toIso8601String(),
      },
    ];

    _expenses = [
      {
        '_id': 'exp-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'driver': 'demo-driver-1',
        'schedule': 'sch-4',
        'category': 'fuel',
        'amountPkr': 2200,
        'expenseDate': todayIso,
        'expenseTime': '09:30',
        'description': 'Diesel refill at Nowshera Road PSO Pump',
        'status': 'approved',
        'createdAt': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
      {
        '_id': 'exp-2',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'driver': 'demo-driver-1',
        'schedule': 'sch-1',
        'category': 'toll',
        'amountPkr': 450,
        'expenseDate': todayIso,
        'expenseTime': '11:15',
        'description': 'Rashakai M1 Motorway Toll Tax',
        'status': 'pending',
        'createdAt': now.subtract(const Duration(minutes: 50)).toIso8601String(),
      },
      {
        '_id': 'exp-3',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'driver': 'demo-driver-2',
        'schedule': 'sch-3',
        'category': 'maintenance',
        'amountPkr': 1500,
        'expenseDate': _pktDateKey(now.subtract(const Duration(days: 1))),
        'expenseTime': '16:20',
        'description': 'Brake pad check & coolant top-up',
        'status': 'approved',
        'createdAt': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
    ];

    _closings = [
      {
        '_id': 'cls-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'closingDateKey': _pktDateKey(now.subtract(const Duration(days: 1))),
        'openingCashPkr': 15000,
        'cashInPkr': 11200,
        'expensesOutPkr': 1500,
        'handoverCashPkr': 24700,
        'notes': 'All cash handed over to Haji Farman Khan at 9 PM.',
        'submittedBy': 'demo-monshi-1',
        'status': 'verified',
        'createdAt': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
    ];

    _settlements = [
      {
        '_id': 'stl-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'schedule': 'sch-4',
        'driver': 'demo-driver-1',
        'grossFarePkr': 2700,
        'addaCommissionPkr': 200,
        'driverExpensePkr': 2200,
        'netPayableToDriverPkr': 300,
        'status': 'settled',
        'settledBy': 'demo-monshi-1',
        'createdAt': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
    ];

    _chatMessages = [
      {
        '_id': 'msg-1',
        'sender': 'demo-superadmin',
        'recipient': 'demo-mgr-1',
        'text': 'Assalam-o-Alaikum Farman Bhai, approve pending drivers after checking licenses.',
        'isRead': false,
        'createdAt': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
      {
        '_id': 'msg-2',
        'sender': 'demo-mgr-1',
        'recipient': 'demo-monshi-1',
        'text': 'Bari #1 Islamabad coach dispatch karnay se pehle counter cash confirm karein.',
        'isRead': false,
        'createdAt': now.subtract(const Duration(hours: 1)).toIso8601String(),
      },
      {
        '_id': 'msg-3',
        'sender': 'demo-monshi-1',
        'recipient': 'demo-driver-1',
        'text': 'Sheraz Bhai, Bari #1 Bay 2 par lagayein — Islamabad ki 2 seats baqi hain.',
        'isRead': false,
        'createdAt': now.subtract(const Duration(minutes: 25)).toIso8601String(),
      },
    ];

    _activities = [
      {
        '_id': 'act-1',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'actorName': 'Ustad Gulzar Monshi',
        'actorRole': 'monshi',
        'action': 'QUEUE_ASSIGNED',
        'summary': 'Assigned Bari #1 to MNA-4420 (Mardan -> Islamabad)',
        'createdAt': now.subtract(const Duration(minutes: 35)).toIso8601String(),
      },
      {
        '_id': 'act-2',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-main',
        'actorName': 'Sheraz Khan Driver',
        'actorRole': 'driver',
        'action': 'EXPENSE_SUBMITTED',
        'summary': 'Submitted PKR 450 Toll Tax expense (Pending Review)',
        'createdAt': now.subtract(const Duration(minutes: 50)).toIso8601String(),
      },
      {
        '_id': 'act-3',
        'adda': 'adda-mrd',
        'stand': 'stand-mrd-hiace',
        'actorName': 'Javed Afridi (Pending)',
        'actorRole': 'driver',
        'action': 'STAFF_REGISTERED',
        'summary': 'New driver & vehicle MRD-9910 requested approval to join MRD-001',
        'createdAt': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
    ];

    _notifications = [
      {
        '_id': 'not-1',
        'title': 'Bari #1 Ready for Boarding',
        'message': 'MNA-4420 is queued at Bay 1 for Islamabad departure.',
        'category': 'booking',
        'isRead': false,
        'createdAt': now.subtract(const Duration(minutes: 30)).toIso8601String(),
      },
      {
        '_id': 'not-2',
        'title': 'Pending Vehicle Approval',
        'message': 'Takht-i-Bahi Grand Hiace (MRD-9910) awaits manager review.',
        'category': 'system',
        'isRead': false,
        'createdAt': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
    ];
  }

  String exportStateJson() => jsonEncode({
        'addas': _addas,
        'stands': _stands,
        'staff': _staff,
        'buses': _buses,
        'routes': _routes,
        'schedules': _schedules,
        'cars': _cars,
        'busBookings': _busBookings,
        'carBookings': _carBookings,
        'expenses': _expenses,
        'closings': _closings,
        'settlements': _settlements,
        'chatMessages': _chatMessages,
        'activities': _activities,
        'notifications': _notifications,
      });

  void importStateJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      List<Map<String, dynamic>> readList(String k) => (decoded[k] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();

      final stands = readList('stands');
      if (stands.isNotEmpty) _stands = stands;
      final staff = readList('staff');
      if (staff.isNotEmpty) _staff = staff;
      final buses = readList('buses');
      if (buses.isNotEmpty) _buses = buses;
      final routes = readList('routes');
      if (routes.isNotEmpty) _routes = routes;
      final schedules = readList('schedules');
      if (schedules.isNotEmpty) _schedules = schedules;
      final cars = readList('cars');
      if (cars.isNotEmpty) _cars = cars;
      if (decoded.containsKey('busBookings')) _busBookings = readList('busBookings');
      if (decoded.containsKey('carBookings')) _carBookings = readList('carBookings');
      if (decoded.containsKey('expenses')) _expenses = readList('expenses');
      if (decoded.containsKey('closings')) _closings = readList('closings');
      if (decoded.containsKey('settlements')) _settlements = readList('settlements');
      if (decoded.containsKey('chatMessages')) _chatMessages = readList('chatMessages');
      if (decoded.containsKey('activities')) _activities = readList('activities');
      if (decoded.containsKey('notifications')) _notifications = readList('notifications');
    } catch (_) {
      // Fall back to defaults safely if persisted JSON is malformed
    }
  }

  Map<String, dynamic> _findById(List<Map<String, dynamic>> list, String? id) {
    if (id == null || id.isEmpty) return <String, dynamic>{};
    return list.firstWhere((e) => e['_id'] == id, orElse: () => <String, dynamic>{});
  }

  Map<String, dynamic> _hydratedUser(Map<String, dynamic> user) {
    final adda = _findById(_addas, user['adda']?.toString());
    final stand = _findById(_stands, user['stand']?.toString());
    return {
      ...user,
      if (adda.isNotEmpty) 'adda': adda,
      if (stand.isNotEmpty) 'stand': stand,
    };
  }

  Map<String, dynamic> getCurrentUserMap() {
    final u = _findById(_staff, currentUserId);
    if (u.isEmpty) return _hydratedUser(_staff.firstWhere((e) => e['_id'] == 'demo-monshi-1'));
    return _hydratedUser(u);
  }

  void setSessionForRole(String demoKeyOrRole) {
    switch (demoKeyOrRole) {
      case 'manager':
        currentUserId = 'demo-mgr-1';
        currentRole = 'manager';
        currentAddaId = 'adda-mrd';
        currentStandId = '';
        break;
      case 'manager_psh':
        currentUserId = 'demo-mgr-psh';
        currentRole = 'manager';
        currentAddaId = 'adda-psh';
        currentStandId = '';
        break;
      case 'driver':
        currentUserId = 'demo-driver-1';
        currentRole = 'driver';
        currentAddaId = 'adda-mrd';
        currentStandId = 'stand-mrd-main';
        break;
      case 'driver2':
        currentUserId = 'demo-driver-2';
        currentRole = 'driver';
        currentAddaId = 'adda-mrd';
        currentStandId = 'stand-mrd-hiace';
        break;
      case 'monshi':
      default:
        currentUserId = 'demo-monshi-1';
        currentRole = 'monshi';
        currentAddaId = 'adda-mrd';
        currentStandId = 'stand-mrd-main';
        break;
    }
  }

  List<Map<String, dynamic>> standsForAddaCode(String code) {
    final clean = code.trim().toUpperCase();
    final adda = _addas.firstWhere((a) => a['code'] == clean && a['status'] == 'active', orElse: () => <String, dynamic>{});
    if (adda.isEmpty) return [];
    return _stands.where((s) => s['adda'] == adda['_id'] && s['status'] == 'active').toList();
  }

  Map<String, dynamic> loginDemo(String identifier, String password) {
    final mapped = roleForDemoCredentials(identifier, password) ?? 'monshi';
    setSessionForRole(mapped);
    return {
      'token': 'offline-demo-jwt-$currentUserId',
      'user': getCurrentUserMap(),
    };
  }

  Map<String, dynamic> _hydrateSchedule(Map<String, dynamic> sc) {
    final busRaw = _findById(_buses, sc['bus']?.toString());
    final routeRaw = _findById(_routes, sc['route']?.toString());
    final standRaw = _findById(_stands, sc['stand']?.toString());
    final driverRaw = _findById(_staff, sc['driver']?.toString());
    final total = (busRaw['totalSeats'] as int?) ?? 18;
    final bookedList = List<String>.from(sc['bookedSeatsList'] as List? ?? []);
    return {
      ...sc,
      'bus': _hydrateBus(busRaw),
      'route': routeRaw,
      if (standRaw.isNotEmpty) 'stand': standRaw,
      if (driverRaw.isNotEmpty) 'driver': driverRaw,
      'totalSeats': total,
      'bookedSeats': bookedList.length,
      'availableSeats': (total - bookedList.length).clamp(0, total),
    };
  }

  Map<String, dynamic> _hydrateBus(Map<String, dynamic> bus) {
    if (bus.isEmpty) return {};
    final stand = _findById(_stands, bus['stand']?.toString());
    final adda = _findById(_addas, bus['adda']?.toString());
    final driver = _findById(_staff, bus['ownerDriver']?.toString());
    return {
      ...bus,
      if (stand.isNotEmpty) 'stand': stand,
      if (adda.isNotEmpty) 'adda': adda,
      if (driver.isNotEmpty) 'ownerDriver': driver,
    };
  }

  Map<String, dynamic> _hydrateBusBooking(Map<String, dynamic> b) {
    final sc = _findById(_schedules, b['schedule']?.toString());
    return {
      ...b,
      if (sc.isNotEmpty) 'schedule': _hydrateSchedule(sc),
    };
  }

  Map<String, dynamic> _hydrateCarBooking(Map<String, dynamic> c) {
    final car = _findById(_cars, c['car']?.toString());
    return {
      ...c,
      if (car.isNotEmpty) 'car': car,
    };
  }

  Map<String, dynamic> _hydrateExpense(Map<String, dynamic> e) {
    final driver = _findById(_staff, e['driver']?.toString());
    final stand = _findById(_stands, e['stand']?.toString());
    final sc = _findById(_schedules, e['schedule']?.toString());
    return {
      ...e,
      if (driver.isNotEmpty) 'driver': driver,
      if (stand.isNotEmpty) 'stand': stand,
      if (sc.isNotEmpty) 'schedule': _hydrateSchedule(sc),
    };
  }

  void _logActivity(String action, String summary, {String? standId}) {
    final me = _findById(_staff, currentUserId);
    _activities.insert(0, {
      '_id': 'act-${++_seqCounter}',
      'adda': currentAddaId,
      'stand': standId ?? (currentStandId.isEmpty ? null : currentStandId),
      'actorName': me['fullName'] ?? 'Staff Member',
      'actorRole': currentRole,
      'action': action,
      'summary': summary,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Response<dynamic> _ok(RequestOptions options, Map<String, dynamic> data, {int statusCode = 200}) {
    return Response(
      requestOptions: options,
      statusCode: statusCode,
      data: {'success': true, 'data': data},
    );
  }

  Response<dynamic> _err(RequestOptions options, String message, int statusCode, String code) {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: options,
        statusCode: statusCode,
        data: {
          'success': false,
          'message': message,
          'code': code,
          'error': {'message': message, 'code': code},
        },
      ),
    );
  }

  Map<String, dynamic> _bodyMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _scopedList(List<Map<String, dynamic>> source, {bool filterStandForMonshi = true}) {
    return source.where((item) {
      if (item['adda'] != currentAddaId) return false;
      if (filterStandForMonshi && currentRole == 'monshi' && currentStandId.isNotEmpty) {
        return item['stand'] == currentStandId || item['stand'] == null;
      }
      return true;
    }).toList();
  }

  Response<dynamic> handle(RequestOptions options) {
    final path = options.path;
    final method = options.method.toUpperCase();
    final qp = options.queryParameters;
    final body = _bodyMap(options.data);

    // 1. Auth & Public Registration Lookup
    if ((path == '/auth/me' || path == '/users/profile') && method == 'GET') {
      return _ok(options, {'user': getCurrentUserMap()});
    }
    if ((path == '/auth/profile' || path == '/users/profile') && method == 'PUT') {
      final idx = _staff.indexWhere((e) => e['_id'] == currentUserId);
      if (idx >= 0) {
        if (body['fullName'] != null) _staff[idx]['fullName'] = body['fullName'];
        if (body['phone'] != null) _staff[idx]['phone'] = body['phone'];
        if (body['city'] != null) _staff[idx]['city'] = body['city'];
      }
      return _ok(options, {'user': getCurrentUserMap()});
    }
    if (path == '/auth/login' && method == 'POST') {
      final id = body['identifier']?.toString() ?? '';
      final pass = body['password']?.toString() ?? '';
      if (!isDemoCredentials(id, pass)) {
        return _err(options, 'Invalid demo credentials.', 401, 'INVALID_CREDENTIALS');
      }
      return _ok(options, loginDemo(id, pass));
    }
    if (path == '/auth/forgot-password' && method == 'POST') {
      return _ok(options, {'devOtpPreview': '123456', 'message': 'Demo OTP generated'});
    }
    if (path == '/auth/verify-otp' && method == 'POST') {
      final otp = body['otp']?.toString().trim() ?? '';
      if (otp != '123456') return _err(options, 'Use demo OTP 123456.', 400, 'INVALID_OTP');
      return _ok(options, {'verified': true});
    }
    if (path == '/auth/reset-password' && method == 'POST') {
      return _ok(options, {'reset': true});
    }
    if (path.startsWith('/auth/addas/') && path.endsWith('/stands') && method == 'GET') {
      final parts = path.split('/');
      final code = parts.length >= 4 ? parts[3].toUpperCase() : '';
      final adda = _addas.firstWhere((a) => a['code'] == code, orElse: () => <String, dynamic>{});
      if (adda.isEmpty) return _err(options, 'No active Adda found for this code.', 404, 'ADDA_NOT_FOUND');
      final stands = _stands.where((s) => s['adda'] == adda['_id'] && s['status'] == 'active').toList();
      return _ok(options, {'adda': adda, 'stands': stands});
    }
    if (path == '/auth/register-staff' && method == 'POST') {
      final code = (body['addaCode']?.toString() ?? '').trim().toUpperCase();
      final adda = _addas.firstWhere((a) => a['code'] == code, orElse: () => <String, dynamic>{});
      if (adda.isEmpty) return _err(options, 'Invalid Adda Code.', 404, 'ADDA_NOT_FOUND');
      final email = (body['email']?.toString() ?? '').trim().toLowerCase();
      if (_staff.any((u) => (u['email']?.toString().toLowerCase() ?? '') == email)) {
        return _err(options, 'Account already exists.', 409, 'USER_EXISTS');
      }
      final newUserId = 'staff-${++_seqCounter}';
      final role = body['role']?.toString() ?? 'driver';
      final standId = body['standId']?.toString();
      final newUser = {
        '_id': newUserId,
        'fullName': body['fullName']?.toString() ?? 'New Staff',
        'email': email,
        'phone': body['phone']?.toString() ?? '',
        'role': role,
        'city': adda['city'] ?? 'Mardan',
        'approvalStatus': 'pending',
        'licenseNumber': body['licenseNumber']?.toString() ?? '',
        'assignedVehicle': body['vehicleRegistrationNumber']?.toString() ?? '',
        'isActive': true,
        'adda': adda['_id'],
        'stand': role == 'manager' ? null : standId,
      };
      _staff.insert(0, newUser);
      if (role == 'driver' && (body['vehicleRegistrationNumber']?.toString().isNotEmpty ?? false)) {
        _buses.insert(0, {
          '_id': 'bus-${++_seqCounter}',
          'adda': adda['_id'],
          'stand': standId,
          'ownerDriver': newUserId,
          'company': {'_id': 'cmp-mrd', 'name': adda['name'], 'code': adda['code']},
          'name': body['vehicleName']?.toString() ?? 'Driver Coach',
          'registrationNumber': body['vehicleRegistrationNumber'].toString().toUpperCase(),
          'busType': body['vehicleCategory']?.toString() ?? 'Hiace',
          'vehicleModel': body['vehicleModel']?.toString() ?? '',
          'totalSeats': int.tryParse('${body['vehicleCapacity'] ?? 16}') ?? 16,
          'amenities': ['AC'],
          'approvalStatus': 'pending',
          'isActive': true,
          'imageGallery': ['asset:standard_bus'],
        });
      }
      _activities.insert(0, {
        '_id': 'act-${++_seqCounter}',
        'adda': adda['_id'],
        'stand': standId,
        'actorName': newUser['fullName'],
        'actorRole': role,
        'action': 'STAFF_REGISTERED',
        'summary': '${newUser['fullName']} registered as $role (Pending Approval)',
        'createdAt': DateTime.now().toIso8601String(),
      });
      return _ok(options, {'user': newUser}, statusCode: 201);
    }

    // 2. Manager Dashboard + Analytics
    if (path == '/management/dashboard' && method == 'GET') {
      final myStands = _stands.where((st) => st['adda'] == currentAddaId).toList();
      final myStaff = _staff.where((u) => u['adda'] == currentAddaId).toList();
      final myBuses = _scopedList(_buses, filterStandForMonshi: false);
      final myRoutes = _scopedList(_routes, filterStandForMonshi: false);
      final myCars = _scopedList(_cars, filterStandForMonshi: false);
      final mySchedules = _scopedList(_schedules, filterStandForMonshi: false);
      final myBusBookings = _scopedList(_busBookings, filterStandForMonshi: false)
          .where((b) => b['status'] != 'cancelled')
          .toList();
      final myCarBookings = _scopedList(_carBookings, filterStandForMonshi: false)
          .where((c) => c['status'] != 'cancelled')
          .toList();
      final myExpenses = _scopedList(_expenses, filterStandForMonshi: false);

      final paidBus = myBusBookings.where((b) => b['paymentStatus'] == 'paid').toList();
      final paidCar = myCarBookings.where((c) => c['paymentStatus'] == 'paid').toList();
      final approvedExp = myExpenses.where((e) => e['status'] == 'approved').toList();
      final todayKey = _pktDateKey();

      final totalBusRev = paidBus.fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0));
      final totalCarRev = paidCar.fold<int>(0, (s, c) => s + ((c['totalPkr'] as int?) ?? 0));
      final totalRev = totalBusRev + totalCarRev;

      final todayRev = paidBus
              .where((b) => _pktDateKey(DateTime.tryParse(b['createdAt']?.toString() ?? '')) == todayKey)
              .fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0)) +
          paidCar
              .where((c) => _pktDateKey(DateTime.tryParse(c['createdAt']?.toString() ?? '')) == todayKey)
              .fold<int>(0, (s, c) => s + ((c['totalPkr'] as int?) ?? 0));

      final totalExp = approvedExp.fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));
      final todayExp = approvedExp
          .where((e) => (e['expenseDate']?.toString() ?? '') == todayKey)
          .fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));

      final totalComm = mySchedules.fold<int>(0, (s, sc) => s + ((sc['addaCommissionPkr'] as int?) ?? 0));
      final settledIds = _scopedList(_settlements, filterStandForMonshi: false)
          .where((st) => st['status'] == 'settled')
          .map((st) => st['schedule']?.toString() ?? '')
          .toSet();
      final pendingSettlements =
          mySchedules.where((sc) => sc['status'] != 'cancelled' && !settledIds.contains(sc['_id'])).length;

      final now = DateTime.now();
      final dailyRevenue = List.generate(7, (idx) {
        final d = now.subtract(Duration(days: 6 - idx));
        final k = _pktDateKey(d);
        final r = paidBus
                .where((b) => _pktDateKey(DateTime.tryParse(b['createdAt']?.toString() ?? '')) == k)
                .fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0)) +
            paidCar
                .where((c) => _pktDateKey(DateTime.tryParse(c['createdAt']?.toString() ?? '')) == k)
                .fold<int>(0, (s, c) => s + ((c['totalPkr'] as int?) ?? 0));
        final ex = approvedExp
            .where((e) => (e['expenseDate']?.toString() ?? '') == k)
            .fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));
        return {'label': k.substring(5), 'revenue': r, 'expenses': ex};
      });

      final weeklyRevenue = List.generate(4, (idx) {
        final w = 3 - idx;
        final label = w == 0 ? 'This Wk' : 'W-$w';
        int rev = 0;
        int ex = 0;
        for (final b in paidBus) {
          final dt = DateTime.tryParse(b['createdAt']?.toString() ?? '') ?? now;
          final diffW = (now.difference(dt).inDays / 7).floor().clamp(0, 99);
          if (diffW == w) rev += (b['totalPkr'] as int?) ?? 0;
        }
        for (final c in paidCar) {
          final dt = DateTime.tryParse(c['createdAt']?.toString() ?? '') ?? now;
          final diffW = (now.difference(dt).inDays / 7).floor().clamp(0, 99);
          if (diffW == w) rev += (c['totalPkr'] as int?) ?? 0;
        }
        for (final e in approvedExp) {
          final dt = DateTime.tryParse(e['createdAt']?.toString() ?? '') ?? now;
          final diffW = (now.difference(dt).inDays / 7).floor().clamp(0, 99);
          if (diffW == w) ex += (e['amountPkr'] as int?) ?? 0;
        }
        return {'label': label, 'revenue': rev, 'expenses': ex};
      });

      final thisMonth = _pktMonthKey(now);
      final monthlyRevenue = List.generate(6, (idx) {
        final offset = 5 - idx;
        final dt = DateTime.utc(now.year, now.month - offset, 15);
        final mk = _pktMonthKey(dt);
        return {
          'label': mk.substring(2),
          'revenue': mk == thisMonth ? totalRev : (totalRev * 0.6).round(),
          'expenses': mk == thisMonth ? totalExp : (totalExp * 0.5).round(),
        };
      });

      final standRevenue = myStands.map((st) {
        final sid = st['_id'];
        final rev = paidBus.where((b) => b['stand'] == sid).fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0)) +
            paidCar.where((c) => c['stand'] == sid).fold<int>(0, (s, c) => s + ((c['totalPkr'] as int?) ?? 0));
        final ex = approvedExp.where((e) => e['stand'] == sid).fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));
        return {'standId': sid, 'name': st['name'], 'code': st['code'], 'revenue': rev, 'expenses': ex, 'profit': rev - ex};
      }).toList();

      return _ok(options, {
        'adda': _findById(_addas, currentAddaId),
        'summary': {
          'totalRevenuePkr': totalRev,
          'todayRevenuePkr': todayRev,
          'totalBusRevenuePkr': totalBusRev,
          'totalCarRevenuePkr': totalCarRev,
          'totalCommissionPkr': totalComm,
          'totalExpensesPkr': totalExp,
          'todayExpensesPkr': todayExp,
          'netRevenuePkr': totalRev - totalExp,
          'todayNetProfitPkr': todayRev - todayExp,
          'activeBuses': myBuses.where((b) => b['approvalStatus'] == 'approved').length,
          'activeCars': myCars.length,
          'activeRoutes': myRoutes.length,
          'totalBusStands': myStands.where((st) => st['status'] == 'active').length,
          'totalSchedules': mySchedules.length,
          'totalBookings': myBusBookings.length + myCarBookings.length,
          'pendingExpensesCount': myExpenses.where((e) => e['status'] == 'pending').length,
          'pendingStaffCount': myStaff.where((u) => u['approvalStatus'] == 'pending').length,
          'pendingVehiclesCount': myBuses.where((b) => b['approvalStatus'] == 'pending').length,
          'pendingSettlementsCount': pendingSettlements,
          'staffCounts': {
            'manager': myStaff.where((u) => u['role'] == 'manager' && u['approvalStatus'] == 'approved').length,
            'monshi': myStaff.where((u) => u['role'] == 'monshi' && u['approvalStatus'] == 'approved').length,
            'driver': myStaff.where((u) => u['role'] == 'driver' && u['approvalStatus'] == 'approved').length,
          },
        },
        'analytics': {
          'dailyRevenue': dailyRevenue,
          'weeklyRevenue': weeklyRevenue,
          'monthlyRevenue': monthlyRevenue,
          'standRevenue': standRevenue,
        },
        'schedules': mySchedules.map(_hydrateSchedule).toList(),
        'recentBusBookings': myBusBookings.map(_hydrateBusBooking).take(10).toList(),
        'recentExpenses': myExpenses.map(_hydrateExpense).take(10).toList(),
        'recentActivities': _scopedList(_activities, filterStandForMonshi: false).take(10).toList(),
      });
    }

    // 3. Monshi Dashboard
    if (path == '/management/monshi/dashboard' && method == 'GET') {
      final stand = _findById(_stands, currentStandId);
      final scList = _scopedList(_schedules);
      final vehiclesCount = _scopedList(_buses).where((b) => b['approvalStatus'] == 'approved').length;
      final todayKey = _pktDateKey();
      return _ok(options, {
        'stand': stand.isEmpty ? null : {...stand, 'adda': _findById(_addas, currentAddaId)},
        'summary': {
          'totalRegisteredVehicles': vehiclesCount,
          'waitingVehicles': scList.where((s) => s['status'] == 'scheduled').length,
          'readyVehicles': scList.where((s) => s['status'] == 'boarding').length,
          'dispatchedVehicles': scList.where((s) => s['status'] == 'departed').length,
          'completedTrips': scList.where((s) => s['status'] == 'completed').length,
          'todayQueueCount': scList.where((s) => (s['queueDateKey'] ?? todayKey) == todayKey).length,
        },
        'todayQueue': scList.where((s) => s['status'] != 'cancelled').map(_hydrateSchedule).toList(),
        'recentActivities': _scopedList(_activities).take(8).toList(),
      });
    }

    // 4. Driver Dashboard & Vehicle
    if (path == '/management/driver/dashboard' && method == 'GET') {
      final me = _findById(_staff, currentUserId);
      final stand = _findById(_stands, me['stand']?.toString());
      final myVehicle = _buses.firstWhere(
        (b) => b['ownerDriver'] == currentUserId,
        orElse: () => _buses.firstWhere(
          (b) => b['registrationNumber'] == me['assignedVehicle'],
          orElse: () => <String, dynamic>{},
        ),
      );
      final myTrips = _schedules.where((sc) => sc['driver'] == currentUserId && sc['adda'] == currentAddaId).toList()
        ..sort((a, b) => ((a['queueNumber'] as int?) ?? 99).compareTo((b['queueNumber'] as int?) ?? 99));
      final myExp = _expenses.where((e) => e['driver'] == currentUserId).toList();
      final todayKey = _pktDateKey();
      final monthKey = _pktMonthKey();
      final activeTrip = myTrips.firstWhere(
        (t) => const ['scheduled', 'boarding', 'departed'].contains(t['status']),
        orElse: () => myTrips.isNotEmpty ? myTrips.first : <String, dynamic>{},
      );
      final standBoard = _schedules
          .where((q) =>
              q['adda'] == currentAddaId &&
              (stand.isEmpty || q['stand'] == stand['_id']) &&
              const ['scheduled', 'boarding', 'departed'].contains(q['status']))
          .toList()
        ..sort((a, b) => ((a['queueNumber'] as int?) ?? 99).compareTo((b['queueNumber'] as int?) ?? 99));
      final qIdx = activeTrip.isNotEmpty ? standBoard.indexWhere((q) => q['_id'] == activeTrip['_id']) : -1;

      return _ok(options, {
        'driver': _hydratedUser(me),
        'stand': stand.isEmpty ? null : {...stand, 'adda': _findById(_addas, currentAddaId)},
        'vehicle': myVehicle.isEmpty ? null : _hydrateBus(myVehicle),
        'activeTrip': activeTrip.isEmpty ? null : _hydrateSchedule(activeTrip),
        'queuePosition': qIdx >= 0 ? qIdx + 1 : activeTrip['queueNumber'],
        'waitingAheadCount': qIdx >= 0 ? qIdx : 0,
        'todayExpensesPkr': myExp
            .where((e) => (e['expenseDate']?.toString() ?? '') == todayKey)
            .fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0)),
        'monthlyExpensesPkr': myExp
            .where((e) => (e['expenseDate']?.toString() ?? '').startsWith(monthKey))
            .fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0)),
        'recentTrips': myTrips.map(_hydrateSchedule).take(6).toList(),
      });
    }

    if (path == '/management/driver/vehicle') {
      final idx = _buses.indexWhere((b) => b['ownerDriver'] == currentUserId);
      if (method == 'GET') {
        if (idx >= 0) return _ok(options, {'vehicle': _hydrateBus(_buses[idx])});
        final me = _findById(_staff, currentUserId);
        final byReg = _buses.firstWhere(
          (b) => b['registrationNumber'] == me['assignedVehicle'],
          orElse: () => <String, dynamic>{},
        );
        return _ok(options, {'vehicle': byReg.isEmpty ? null : _hydrateBus(byReg)});
      }
      if (method == 'PUT') {
        if (idx < 0) return _err(options, 'No vehicle registered under your driver account.', 404, 'VEHICLE_NOT_FOUND');
        if (body['name'] != null) _buses[idx]['name'] = body['name'];
        if (body['vehicleModel'] != null) _buses[idx]['vehicleModel'] = body['vehicleModel'];
        if (body['busType'] != null) _buses[idx]['busType'] = body['busType'];
        if (body['description'] != null) _buses[idx]['description'] = body['description'];
        if (body['totalSeats'] != null && _buses[idx]['approvalStatus'] == 'pending') {
          _buses[idx]['totalSeats'] = int.tryParse('${body['totalSeats']}') ?? _buses[idx]['totalSeats'];
        }
        _logActivity('VEHICLE_UPDATED', 'Updated vehicle ${_buses[idx]['registrationNumber']}');
        return _ok(options, {'vehicle': _hydrateBus(_buses[idx])});
      }
    }

    // 5. Stands CRUD & Stand Details
    if (path == '/management/stands') {
      final myStands = _stands.where((s) => s['adda'] == currentAddaId).toList();
      if (method == 'GET') {
        final hydrated = myStands.map((st) {
          final sid = st['_id'];
          return {
            ...st,
            'monshiCount': _staff.where((u) => u['stand'] == sid && u['role'] == 'monshi').length,
            'driverCount': _staff.where((u) => u['stand'] == sid && u['role'] == 'driver').length,
            'vehicleCount': _buses.where((b) => b['stand'] == sid).length,
          };
        }).toList();
        return _ok(options, {'stands': hydrated});
      }
      if (method == 'POST') {
        final st = {
          '_id': 'stand-${++_seqCounter}',
          'adda': currentAddaId,
          'name': body['name']?.toString() ?? 'New Stand',
          'code': (body['code']?.toString().isNotEmpty == true)
              ? body['code'].toString().toUpperCase()
              : 'MRD-STN-$_seqCounter',
          'location': body['location']?.toString() ?? '',
          'description': body['description']?.toString() ?? '',
          'status': 'active',
        };
        _stands.add(st);
        _logActivity('STAND_CREATED', 'Created Bus Stand ${st['name']} (${st['code']})', standId: st['_id'].toString());
        return _ok(options, {'stand': st}, statusCode: 201);
      }
    }
    if (path.startsWith('/management/stands/')) {
      final parts = path.split('/');
      final standId = parts.length >= 4 ? parts[3] : '';
      final stIdx = _stands.indexWhere((s) => s['_id'] == standId && s['adda'] == currentAddaId);
      if (stIdx < 0) return _err(options, 'Bus Stand not found.', 404, 'STAND_NOT_FOUND');

      if (path.endsWith('/toggle') && method == 'PATCH') {
        _stands[stIdx]['status'] = _stands[stIdx]['status'] == 'active' ? 'inactive' : 'active';
        _logActivity('STAND_STATUS_CHANGED', 'Changed stand ${_stands[stIdx]['name']} status to ${_stands[stIdx]['status']}');
        return _ok(options, {'stand': _stands[stIdx]});
      }
      if (path.endsWith('/details') && method == 'GET') {
        final sid = _stands[stIdx]['_id'];
        final monshis = _staff.where((u) => u['stand'] == sid && u['role'] == 'monshi').toList();
        final drivers = _staff.where((u) => u['stand'] == sid && u['role'] == 'driver').toList();
        final vehicles = _buses.where((b) => b['stand'] == sid).map(_hydrateBus).toList();
        final paidRev = _busBookings
                .where((b) => b['stand'] == sid && b['paymentStatus'] == 'paid')
                .fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0)) +
            _carBookings
                .where((c) => c['stand'] == sid && c['paymentStatus'] == 'paid')
                .fold<int>(0, (s, c) => s + ((c['totalPkr'] as int?) ?? 0));
        final exp = _expenses
            .where((e) => e['stand'] == sid && e['status'] == 'approved')
            .fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));
        return _ok(options, {
          'stand': _stands[stIdx],
          'monshis': monshis,
          'drivers': drivers,
          'vehicles': vehicles,
          'financials': {'revenuePkr': paidRev, 'expensesPkr': exp, 'netProfitPkr': paidRev - exp},
        });
      }
      if (method == 'PUT') {
        if (body['name'] != null) _stands[stIdx]['name'] = body['name'];
        if (body['location'] != null) _stands[stIdx]['location'] = body['location'];
        if (body['description'] != null) _stands[stIdx]['description'] = body['description'];
        return _ok(options, {'stand': _stands[stIdx]});
      }
    }

    // 6. Staff Management
    if (path == '/management/staff') {
      if (method == 'GET') {
        final statusFilter = qp['approvalStatus']?.toString();
        final list = _staff.where((u) {
          if (u['adda'] != currentAddaId) return false;
          if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'all' && u['approvalStatus'] != statusFilter) {
            return false;
          }
          return true;
        }).map(_hydratedUser).toList();
        return _ok(options, {'staff': list});
      }
      if (method == 'POST') {
        final created = {
          '_id': 'staff-${++_seqCounter}',
          'fullName': body['fullName']?.toString() ?? 'New Staff',
          'email': body['email']?.toString() ?? 'staff$_seqCounter@mardanadda.pk',
          'phone': body['phone']?.toString() ?? '+923001119999',
          'role': body['role']?.toString() ?? 'driver',
          'city': body['city']?.toString() ?? 'Mardan',
          'approvalStatus': 'approved',
          'licenseNumber': body['licenseNumber']?.toString() ?? '',
          'assignedVehicle': body['assignedVehicle']?.toString() ?? '',
          'isActive': true,
          'adda': currentAddaId,
          'stand': body['standId']?.toString(),
        };
        _staff.insert(0, created);
        _logActivity('STAFF_CREATED', 'Added ${created['fullName']} (${created['role']})');
        return _ok(options, {'staff': _hydratedUser(created)}, statusCode: 201);
      }
    }
    if (path.startsWith('/management/staff/')) {
      final parts = path.split('/');
      final id = parts.length >= 4 ? parts[3] : '';
      final idx = _staff.indexWhere((u) => u['_id'] == id && u['adda'] == currentAddaId);
      if (idx < 0) return _err(options, 'Staff member not found.', 404, 'STAFF_NOT_FOUND');

      if (path.endsWith('/approval') && method == 'PATCH') {
        final decision = body['approvalStatus']?.toString() ?? 'approved';
        _staff[idx]['approvalStatus'] = decision;
        if (decision == 'approved') _staff[idx]['isActive'] = true;
        _logActivity('STAFF_APPROVAL', '${_staff[idx]['fullName']} status set to $decision');
        return _ok(options, {'staff': _hydratedUser(_staff[idx])});
      }
      if (path.endsWith('/assign') && method == 'PATCH') {
        _staff[idx]['stand'] = body['standId']?.toString();
        _logActivity('STAFF_ASSIGNED', 'Assigned ${_staff[idx]['fullName']} to stand');
        return _ok(options, {'staff': _hydratedUser(_staff[idx])});
      }
      if (path.endsWith('/toggle') && method == 'PATCH') {
        _staff[idx]['isActive'] = !(_staff[idx]['isActive'] as bool? ?? true);
        return _ok(options, {'staff': _hydratedUser(_staff[idx])});
      }
    }

    // 7. Vehicles Directory & Approvals
    if (path == '/management/vehicles' && method == 'GET') {
      final cat = qp['category']?.toString();
      final appFilter = qp['approvalStatus']?.toString();
      final search = (qp['search']?.toString() ?? '').trim().toLowerCase();
      final list = _scopedList(_buses).where((b) {
        if (cat != null && cat.isNotEmpty && cat != 'All' && b['busType'] != cat) return false;
        if (appFilter != null && appFilter.isNotEmpty && appFilter != 'all') {
          if (b['approvalStatus'] != appFilter) return false;
        } else if (currentRole == 'monshi') {
          if (b['approvalStatus'] != 'approved') return false;
        }
        if (search.isNotEmpty) {
          final hay = '${b['name']} ${b['registrationNumber']} ${b['busType']} ${b['vehicleModel']}'.toLowerCase();
          if (!hay.contains(search)) return false;
        }
        return true;
      }).map(_hydrateBus).toList();
      return _ok(options, {'vehicles': list});
    }
    if (path.startsWith('/management/vehicles/') && path.endsWith('/approval') && method == 'PATCH') {
      final parts = path.split('/');
      final id = parts.length >= 4 ? parts[3] : '';
      final idx = _buses.indexWhere((b) => b['_id'] == id && b['adda'] == currentAddaId);
      if (idx < 0) return _err(options, 'Vehicle not found.', 404, 'VEHICLE_NOT_FOUND');
      final decision = body['approvalStatus']?.toString() ?? 'approved';
      _buses[idx]['approvalStatus'] = decision;
      if (decision == 'approved') {
        _buses[idx]['isActive'] = true;
        final ownerId = _buses[idx]['ownerDriver']?.toString();
        if (ownerId != null) {
          final dIdx = _staff.indexWhere((u) => u['_id'] == ownerId);
          if (dIdx >= 0 && _staff[dIdx]['approvalStatus'] == 'pending') {
            _staff[dIdx]['approvalStatus'] = 'approved';
          }
        }
      }
      _logActivity('VEHICLE_APPROVAL', 'Vehicle ${_buses[idx]['registrationNumber']} marked $decision');
      return _ok(options, {'vehicle': _hydrateBus(_buses[idx])});
    }

    // 8. Fleet Resources, Create Bus/Route/Car
    if (path == '/management/fleet' && method == 'GET') {
      return _ok(options, {
        'stands': _stands.where((s) => s['adda'] == currentAddaId && s['status'] == 'active').toList(),
        'buses': _scopedList(_buses).where((b) => b['approvalStatus'] == 'approved').map(_hydrateBus).toList(),
        'routes': _scopedList(_routes),
        'cars': _scopedList(_cars),
        'drivers': _staff
            .where((u) => u['adda'] == currentAddaId && u['role'] == 'driver' && u['approvalStatus'] == 'approved')
            .toList(),
      });
    }
    if (path == '/management/buses' && method == 'POST') {
      final b = {
        '_id': 'bus-${++_seqCounter}',
        'adda': currentAddaId,
        'stand': body['standId']?.toString() ?? (_stands.firstWhere((s) => s['adda'] == currentAddaId)['_id']),
        'ownerDriver': body['ownerDriverId']?.toString(),
        'company': {'_id': 'cmp-mrd', 'name': 'Mardan Adda Express', 'code': 'MRD'},
        'name': body['name']?.toString() ?? 'New Coach',
        'registrationNumber': (body['registrationNumber']?.toString() ?? 'MRD-$_seqCounter').toUpperCase(),
        'busType': body['busType']?.toString() ?? 'Hiace',
        'vehicleModel': body['vehicleModel']?.toString() ?? '',
        'totalSeats': int.tryParse('${body['totalSeats'] ?? 18}') ?? 18,
        'amenities': ['AC', 'Wi-Fi'],
        'approvalStatus': 'approved',
        'isActive': true,
        'imageGallery': ['asset:standard_bus'],
      };
      _buses.insert(0, b);
      _logActivity('VEHICLE_CREATED', 'Added ${b['name']} (${b['registrationNumber']})');
      return _ok(options, {'bus': _hydrateBus(b)}, statusCode: 201);
    }
    if (path == '/management/routes' && method == 'POST') {
      final r = {
        '_id': 'route-${++_seqCounter}',
        'adda': currentAddaId,
        'stand': body['standId']?.toString(),
        'originCity': body['originCity']?.toString() ?? 'Mardan',
        'originTerminal': body['originTerminal']?.toString() ?? 'Mardan General Adda',
        'destinationCity': body['destinationCity']?.toString() ?? 'Islamabad',
        'destinationTerminal': body['destinationTerminal']?.toString() ?? 'Faizabad Adda',
        'distanceKm': int.tryParse('${body['distanceKm'] ?? 140}') ?? 140,
        'estimatedDurationMinutes': int.tryParse('${body['estimatedDurationMinutes'] ?? 135}') ?? 135,
        'baseFarePkr': int.tryParse('${body['baseFarePkr'] ?? 950}') ?? 950,
        'isActive': true,
      };
      _routes.insert(0, r);
      _logActivity('ROUTE_CREATED', 'Added route ${r['originCity']} -> ${r['destinationCity']}');
      return _ok(options, {'route': r}, statusCode: 201);
    }
    if (path == '/management/cars' && method == 'POST') {
      final c = {
        '_id': 'car-${++_seqCounter}',
        'adda': currentAddaId,
        'stand': body['standId']?.toString() ?? (_stands.firstWhere((s) => s['adda'] == currentAddaId)['_id']),
        'name': body['name']?.toString() ?? 'Rental Vehicle',
        'brand': body['brand']?.toString() ?? 'Toyota',
        'model': body['model']?.toString() ?? 'Corolla',
        'year': 2023,
        'category': body['category']?.toString() ?? 'Sedan',
        'city': 'Mardan',
        'seats': int.tryParse('${body['seats'] ?? 5}') ?? 5,
        'transmission': body['transmission']?.toString() ?? 'Automatic',
        'fuelType': body['fuelType']?.toString() ?? 'Petrol',
        'dailyRatePkr': int.tryParse('${body['dailyRatePkr'] ?? 6500}') ?? 6500,
        'withDriverDailyRatePkr': int.tryParse('${body['withDriverDailyRatePkr'] ?? 8500}') ?? 8500,
        'imageUrl': 'asset:sedan_car',
        'rating': 4.8,
        'isAvailable': true,
        'description': body['description']?.toString() ?? 'Stand rental vehicle',
      };
      _cars.insert(0, c);
      return _ok(options, {'car': c}, statusCode: 201);
    }

    // 9. Bari / Queue Schedules (Strict Unique Queue # Check)
    if (path == '/management/schedules') {
      if (method == 'GET') {
        final dateFilter = qp['date']?.toString();
        final list = _scopedList(_schedules).where((sc) {
          if (dateFilter != null && dateFilter.isNotEmpty) {
            return (sc['queueDateKey'] ?? _pktDateKey(DateTime.tryParse(sc['departureTime']?.toString() ?? ''))) == dateFilter;
          }
          return true;
        }).toList()
          ..sort((a, b) => ((a['queueNumber'] as int?) ?? 99).compareTo((b['queueNumber'] as int?) ?? 99));
        return _ok(options, {'schedules': list.map(_hydrateSchedule).toList()});
      }
      if (method == 'POST') {
        final busId = body['busId']?.toString() ?? _buses.first['_id'].toString();
        final busObj = _findById(_buses, busId);
        if (busObj['approvalStatus'] != 'approved') {
          return _err(options, 'Vehicle must be approved before entering the Bari queue.', 400, 'VEHICLE_NOT_APPROVED');
        }
        final standId = body['standId']?.toString() ??
            busObj['stand']?.toString() ??
            (currentStandId.isNotEmpty ? currentStandId : _stands.firstWhere((s) => s['adda'] == currentAddaId)['_id'].toString());
        final qNum = int.tryParse('${body['queueNumber'] ?? ''}') ?? (_scopedList(_schedules).length + 1);
        final depStr = body['departureTime']?.toString() ?? DateTime.now().add(const Duration(minutes: 45)).toIso8601String();
        final qDateKey = _pktDateKey(DateTime.tryParse(depStr));

        final conflict = _schedules.any((sc) =>
            sc['adda'] == currentAddaId &&
            sc['stand'] == standId &&
            (sc['queueDateKey'] ?? qDateKey) == qDateKey &&
            sc['queueNumber'] == qNum &&
            const ['scheduled', 'boarding', 'departed'].contains(sc['status']));
        if (conflict) {
          return _err(options, 'Queue/Bari #$qNum is already assigned in this stand today.', 409, 'QUEUE_NUMBER_CONFLICT');
        }

        final sc = {
          '_id': 'sch-${++_seqCounter}',
          'adda': currentAddaId,
          'stand': standId,
          'bus': busId,
          'route': body['routeId']?.toString() ?? _routes.first['_id'].toString(),
          'driver': body['driverId']?.toString() ?? busObj['ownerDriver'],
          'queueNumber': qNum,
          'queueDateKey': qDateKey,
          'addaCommissionPkr': int.tryParse('${body['addaCommissionPkr'] ?? 300}') ?? 300,
          'departureTime': depStr,
          'arrivalTime': DateTime.now().add(const Duration(hours: 3)).toIso8601String(),
          'farePkr': int.tryParse('${body['farePkr'] ?? 950}') ?? 950,
          'status': 'scheduled',
          'bookedSeatsList': <String>[],
        };
        _schedules.add(sc);
        _logActivity('QUEUE_ASSIGNED', 'Assigned Bari #$qNum on ${busObj['registrationNumber'] ?? ''}', standId: standId);
        return _ok(options, {'schedule': _hydrateSchedule(sc)}, statusCode: 201);
      }
    }

    if (path.startsWith('/management/schedules/') && path.endsWith('/status') && method == 'PATCH') {
      final parts = path.split('/');
      final id = parts.length >= 4 ? parts[3] : '';
      final idx = _schedules.indexWhere((s) => s['_id'] == id && s['adda'] == currentAddaId);
      if (idx < 0) return _err(options, 'Schedule not found.', 404, 'SCHEDULE_NOT_FOUND');
      final sc = _schedules[idx];
      if (currentRole == 'driver' && sc['driver'] != currentUserId) {
        return _err(options, 'Drivers can only update their own assigned trips.', 403, 'FORBIDDEN');
      }
      if (body['status'] != null) sc['status'] = body['status'].toString();
      if (body['queueNumber'] != null) {
        final nextQ = int.tryParse('${body['queueNumber']}');
        if (nextQ != null && nextQ > 0) {
          final dup = _schedules.any((other) =>
              other['_id'] != id &&
              other['stand'] == sc['stand'] &&
              other['queueDateKey'] == sc['queueDateKey'] &&
              other['queueNumber'] == nextQ &&
              const ['scheduled', 'boarding', 'departed'].contains(other['status']));
          if (dup) return _err(options, 'Queue/Bari #$nextQ is already active in this stand.', 409, 'QUEUE_NUMBER_CONFLICT');
          sc['queueNumber'] = nextQ;
        }
      }
      _logActivity('SCHEDULE_STATUS_UPDATED', 'Bari #${sc['queueNumber']} status -> ${sc['status']}');
      return _ok(options, {'schedule': _hydrateSchedule(sc)});
    }

    // 10. Counter Bookings & Settlements
    if (path == '/management/bookings' && method == 'GET') {
      final search = (qp['search']?.toString() ?? '').trim().toLowerCase();
      final status = qp['paymentStatus']?.toString();
      final buses = _scopedList(_busBookings).where((b) {
        if (status != null && status.isNotEmpty && status != 'all' && b['paymentStatus'] != status) return false;
        if (search.isNotEmpty && !('${b['bookingReference']}'.toLowerCase().contains(search))) return false;
        return true;
      }).map(_hydrateBusBooking).toList();
      final cars = _scopedList(_carBookings).where((c) {
        if (status != null && status.isNotEmpty && status != 'all' && c['paymentStatus'] != status) return false;
        if (search.isNotEmpty && !('${c['bookingReference']}'.toLowerCase().contains(search))) return false;
        return true;
      }).map(_hydrateCarBooking).toList();
      return _ok(options, {'busBookings': buses, 'carBookings': cars});
    }
    if (path.startsWith('/management/bookings/') && path.endsWith('/settle') && method == 'PUT') {
      final parts = path.split('/');
      final id = parts.length >= 4 ? parts[3] : '';
      final idx = _busBookings.indexWhere((b) => b['_id'] == id && b['adda'] == currentAddaId);
      if (idx >= 0) {
        _busBookings[idx]['paymentStatus'] = 'paid';
        _busBookings[idx]['status'] = 'confirmed';
        _logActivity('BOOKING_SETTLED', 'Settled Bus booking ${_busBookings[idx]['bookingReference']}');
        return _ok(options, {'booking': _hydrateBusBooking(_busBookings[idx]), 'type': 'bus'});
      }
      final cIdx = _carBookings.indexWhere((c) => c['_id'] == id && c['adda'] == currentAddaId);
      if (cIdx >= 0) {
        _carBookings[cIdx]['paymentStatus'] = 'paid';
        _carBookings[cIdx]['status'] = 'confirmed';
        _logActivity('BOOKING_SETTLED', 'Settled Car booking ${_carBookings[cIdx]['bookingReference']}');
        return _ok(options, {'booking': _hydrateCarBooking(_carBookings[cIdx]), 'type': 'car'});
      }
      return _err(options, 'Booking not found.', 404, 'BOOKING_NOT_FOUND');
    }

    // 11. Driver Trips & Manifest
    if (path == '/management/driver/trips' && method == 'GET') {
      final trips = _schedules.where((sc) {
        if (sc['adda'] != currentAddaId) return false;
        if (currentRole == 'driver') return sc['driver'] == currentUserId;
        return true;
      }).toList()
        ..sort((a, b) => ((a['queueNumber'] as int?) ?? 99).compareTo((b['queueNumber'] as int?) ?? 99));
      return _ok(options, {'trips': trips.map(_hydrateSchedule).toList()});
    }
    if (path.startsWith('/management/driver/trips/') && path.endsWith('/manifest') && method == 'GET') {
      final parts = path.split('/');
      final scId = parts.length >= 5 ? parts[4] : '';
      final bookings = _busBookings.where((b) => b['schedule'] == scId && b['status'] != 'cancelled').map(_hydrateBusBooking).toList();
      final passengers = <Map<String, dynamic>>[];
      for (final b in bookings) {
        final seats = List<String>.from(b['seatNumbers'] as List? ?? []);
        final pax = List<Map<String, dynamic>>.from((b['passengers'] as List? ?? []).map((p) => Map<String, dynamic>.from(p as Map)));
        for (int i = 0; i < pax.length; i++) {
          passengers.add({
            'seatNumber': i < seats.length ? seats[i] : '',
            'fullName': pax[i]['fullName'] ?? '',
            'phone': pax[i]['phone'] ?? b['contactPhone'] ?? '',
            'bookingReference': b['bookingReference'] ?? '',
            'paymentStatus': b['paymentStatus'] ?? 'pending',
          });
        }
      }
      return _ok(options, {'passengers': passengers, 'bookings': bookings});
    }

    // 12. Expenses (Driver isolated, validated > 0, editable when pending)
    if (path == '/management/expenses') {
      if (method == 'GET') {
        final list = _scopedList(_expenses, filterStandForMonshi: false).where((e) {
          if (currentRole == 'driver') return e['driver'] == currentUserId;
          return true;
        }).map(_hydrateExpense).toList();
        return _ok(options, {'expenses': list});
      }
      if (method == 'POST') {
        final amt = int.tryParse('${body['amountPkr'] ?? 0}') ?? 0;
        if (amt <= 0) {
          return _err(options, 'Expense amount must be greater than zero.', 400, 'VALIDATION_ERROR');
        }
        final me = _findById(_staff, currentUserId);
        final created = {
          '_id': 'exp-${++_seqCounter}',
          'adda': currentAddaId,
          'stand': body['standId']?.toString() ?? me['stand']?.toString(),
          'driver': currentUserId,
          'schedule': body['scheduleId']?.toString(),
          'category': body['category']?.toString() ?? 'fuel',
          'amountPkr': amt,
          'expenseDate': body['expenseDate']?.toString() ?? _pktDateKey(),
          'expenseTime': body['expenseTime']?.toString() ?? _pktTimeLabel(),
          'description': body['description']?.toString() ?? '',
          'status': 'pending',
          'createdAt': DateTime.now().toIso8601String(),
        };
        _expenses.insert(0, created);
        _logActivity('EXPENSE_SUBMITTED', 'Submitted PKR $amt (${created['category']}) expense');
        return _ok(options, {'expense': _hydrateExpense(created)}, statusCode: 201);
      }
    }
    if (path.startsWith('/management/expenses/')) {
      final parts = path.split('/');
      final id = parts.length >= 4 ? parts[3] : '';
      final idx = _expenses.indexWhere((e) => e['_id'] == id && e['adda'] == currentAddaId);
      if (idx < 0) return _err(options, 'Expense not found.', 404, 'EXPENSE_NOT_FOUND');

      if (path.endsWith('/status') && method == 'PATCH') {
        _expenses[idx]['status'] = body['status']?.toString() ?? 'approved';
        _logActivity('EXPENSE_REVIEWED', 'Marked expense PKR ${_expenses[idx]['amountPkr']} as ${_expenses[idx]['status']}');
        return _ok(options, {'expense': _hydrateExpense(_expenses[idx])});
      }
      if (method == 'PUT') {
        if (currentRole == 'driver' && _expenses[idx]['driver'] != currentUserId) {
          return _err(options, 'You can only edit your own expenses.', 403, 'FORBIDDEN');
        }
        if (_expenses[idx]['status'] != 'pending') {
          return _err(options, 'Only pending expenses can be edited.', 400, 'EXPENSE_LOCKED');
        }
        if (body['amountPkr'] != null) {
          final amt = int.tryParse('${body['amountPkr']}') ?? 0;
          if (amt <= 0) return _err(options, 'Amount must be greater than zero.', 400, 'VALIDATION_ERROR');
          _expenses[idx]['amountPkr'] = amt;
        }
        if (body['category'] != null) _expenses[idx]['category'] = body['category'];
        if (body['description'] != null) _expenses[idx]['description'] = body['description'];
        if (body['expenseDate'] != null) _expenses[idx]['expenseDate'] = body['expenseDate'];
        if (body['expenseTime'] != null) _expenses[idx]['expenseTime'] = body['expenseTime'];
        return _ok(options, {'expense': _hydrateExpense(_expenses[idx])});
      }
    }

    // 13. Roznamcha & Trip Settlements
    if (path == '/management/roznamcha') {
      if (method == 'GET') {
        final dateKey = qp['date']?.toString() ?? _pktDateKey();
        final paidBus = _scopedList(_busBookings, filterStandForMonshi: false)
            .where((b) => b['paymentStatus'] == 'paid' && _pktDateKey(DateTime.tryParse(b['createdAt']?.toString() ?? '')) == dateKey)
            .toList();
        final paidCar = _scopedList(_carBookings, filterStandForMonshi: false)
            .where((c) => c['paymentStatus'] == 'paid' && _pktDateKey(DateTime.tryParse(c['createdAt']?.toString() ?? '')) == dateKey)
            .toList();
        final exp = _scopedList(_expenses, filterStandForMonshi: false)
            .where((e) => e['status'] == 'approved' && (e['expenseDate'] ?? '') == dateKey)
            .toList();
        final busCash = paidBus.fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0));
        final carCash = paidCar.fold<int>(0, (s, c) => s + ((c['totalPkr'] as int?) ?? 0));
        final expTotal = exp.fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));
        final closings = _scopedList(_closings, filterStandForMonshi: false);
        final todayClosing = closings.firstWhere((c) => c['closingDateKey'] == dateKey, orElse: () => <String, dynamic>{});
        return _ok(options, {
          'date': dateKey,
          'liveSummary': {
            'busCashPkr': busCash,
            'carCashPkr': carCash,
            'cashInPkr': busCash + carCash,
            'expensesOutPkr': expTotal,
            'netCashPkr': (busCash + carCash) - expTotal,
            'busBookingsCount': paidBus.length,
            'carBookingsCount': paidCar.length,
          },
          'closing': todayClosing.isEmpty ? null : todayClosing,
          'history': closings,
        });
      }
      if (method == 'POST') {
        final dateKey = body['date']?.toString() ?? _pktDateKey();
        final entry = {
          '_id': 'cls-${++_seqCounter}',
          'adda': currentAddaId,
          'stand': currentStandId.isEmpty ? null : currentStandId,
          'closingDateKey': dateKey,
          'openingCashPkr': int.tryParse('${body['openingCashPkr'] ?? 0}') ?? 0,
          'cashInPkr': int.tryParse('${body['cashInPkr'] ?? 0}') ?? 0,
          'expensesOutPkr': int.tryParse('${body['expensesOutPkr'] ?? 0}') ?? 0,
          'handoverCashPkr': int.tryParse('${body['handoverCashPkr'] ?? 0}') ?? 0,
          'notes': body['notes']?.toString() ?? '',
          'submittedBy': currentUserId,
          'status': 'submitted',
          'createdAt': DateTime.now().toIso8601String(),
        };
        _closings.insert(0, entry);
        _logActivity('ROZNAMCHA_SUBMITTED', 'Submitted Roznamcha for $dateKey');
        return _ok(options, {'closing': entry}, statusCode: 201);
      }
    }
    if (path.startsWith('/management/roznamcha/') && path.endsWith('/verify') && method == 'PATCH') {
      final id = path.split('/')[3];
      final idx = _closings.indexWhere((c) => c['_id'] == id && c['adda'] == currentAddaId);
      if (idx >= 0) {
        _closings[idx]['status'] = 'verified';
        return _ok(options, {'closing': _closings[idx]});
      }
    }
    if (path == '/management/settlements') {
      if (method == 'GET') {
        final list = _scopedList(_settlements, filterStandForMonshi: false).where((st) {
          if (currentRole == 'driver') return st['driver'] == currentUserId;
          return true;
        }).map((st) {
          final sc = _findById(_schedules, st['schedule']?.toString());
          final dr = _findById(_staff, st['driver']?.toString());
          return {...st, if (sc.isNotEmpty) 'schedule': _hydrateSchedule(sc), if (dr.isNotEmpty) 'driver': dr};
        }).toList();
        return _ok(options, {'settlements': list});
      }
      if (method == 'POST') {
        final scId = body['scheduleId']?.toString() ?? '';
        final sc = _findById(_schedules, scId);
        final gross = _busBookings
            .where((b) => b['schedule'] == scId && b['paymentStatus'] == 'paid')
            .fold<int>(0, (s, b) => s + ((b['totalPkr'] as int?) ?? 0));
        final comm = (sc['addaCommissionPkr'] as int?) ?? 300;
        final exp = _expenses
            .where((e) => e['schedule'] == scId && e['status'] == 'approved')
            .fold<int>(0, (s, e) => s + ((e['amountPkr'] as int?) ?? 0));
        final stl = {
          '_id': 'stl-${++_seqCounter}',
          'adda': currentAddaId,
          'stand': sc['stand'],
          'schedule': scId,
          'driver': sc['driver'],
          'grossFarePkr': gross,
          'addaCommissionPkr': comm,
          'driverExpensePkr': exp,
          'netPayableToDriverPkr': gross - comm - exp,
          'status': 'settled',
          'settledBy': currentUserId,
          'createdAt': DateTime.now().toIso8601String(),
        };
        _settlements.insert(0, stl);
        _logActivity('TRIP_SETTLED', 'Settled Bari #${sc['queueNumber']} (${stl['netPayableToDriverPkr']} PKR)');
        return _ok(options, {'settlement': stl}, statusCode: 201);
      }
    }

    // 14. RBAC Staff Chat
    if (path == '/management/chats/contacts' && method == 'GET') {
      final peers = _staff.where((u) {
        if (u['_id'] == currentUserId || u['approvalStatus'] != 'approved') return false;
        final r = u['role']?.toString() ?? '';
        if (currentRole == 'manager') {
          return r == 'super_admin' || (u['adda'] == currentAddaId && (r == 'monshi' || r == 'driver'));
        }
        if (currentRole == 'monshi') {
          return u['adda'] == currentAddaId && (r == 'manager' || r == 'driver');
        }
        if (currentRole == 'driver') {
          return u['adda'] == currentAddaId && r == 'monshi';
        }
        return false;
      }).map((peer) {
        final pid = peer['_id'];
        final conv = _chatMessages
            .where((m) =>
                (m['sender'] == currentUserId && m['recipient'] == pid) ||
                (m['sender'] == pid && m['recipient'] == currentUserId))
            .toList();
        final last = conv.isNotEmpty ? conv.last : null;
        final unread = conv.where((m) => m['sender'] == pid && m['recipient'] == currentUserId && m['isRead'] != true).length;
        final adda = _findById(_addas, peer['adda']?.toString());
        final stand = _findById(_stands, peer['stand']?.toString());
        return {
          ...peer,
          'addaName': adda['name'] ?? '',
          'standName': stand['name'] ?? '',
          'online': true,
          'lastMessage': last?['text'] ?? '',
          'lastMessageAt': last?['createdAt'],
          'unreadCount': unread,
        };
      }).toList();
      return _ok(options, {'contacts': peers});
    }
    if (path.startsWith('/management/chats/messages/')) {
      final peerId = path.split('/').last;
      if (method == 'GET') {
        for (final m in _chatMessages) {
          if (m['sender'] == peerId && m['recipient'] == currentUserId) m['isRead'] = true;
        }
        final conv = _chatMessages
            .where((m) =>
                (m['sender'] == currentUserId && m['recipient'] == peerId) ||
                (m['sender'] == peerId && m['recipient'] == currentUserId))
            .toList();
        return _ok(options, {'messages': conv});
      }
      if (method == 'POST') {
        final msg = {
          '_id': 'msg-${++_seqCounter}',
          'sender': currentUserId,
          'recipient': peerId,
          'text': body['text']?.toString() ?? '',
          'isRead': false,
          'createdAt': DateTime.now().toIso8601String(),
        };
        _chatMessages.add(msg);
        return _ok(options, {'message': msg}, statusCode: 201);
      }
    }

    // 15. Activities & Notifications
    if (path == '/management/activities' && method == 'GET') {
      return _ok(options, {'activities': _scopedList(_activities).take(30).toList()});
    }
    if (path == '/notifications' && method == 'GET') {
      return _ok(options, {
        'notifications': _notifications,
        'unreadCount': _notifications.where((n) => n['isRead'] != true).length,
      });
    }
    if (path == '/notifications/read-all' && method == 'PATCH') {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
      return _ok(options, {'updated': true});
    }

    // 16. Booking / Parchi Flows (Preserved)
    if (path == '/buses' && method == 'GET') {
      return _ok(options, {'schedules': _scopedList(_schedules).map(_hydrateSchedule).toList()});
    }
    if (path.startsWith('/buses/schedules/') && path.endsWith('/seats') && method == 'GET') {
      final scId = path.split('/')[3];
      final sc = _findById(_schedules, scId);
      final bus = _findById(_buses, sc['bus']?.toString());
      final totalSeats = (bus['totalSeats'] as int?) ?? 18;
      final booked = List<String>.from(sc['bookedSeatsList'] as List? ?? []);
      const cols = ['A', 'B', 'C', 'D'];
      final seats = List.generate(totalSeats, (i) {
        final row = (i ~/ 4) + 1;
        final col = cols[i % 4];
        final numStr = '$row$col';
        return {
          '_id': '$scId-$numStr',
          'seatNumber': numStr,
          'row': row,
          'col': (i % 4) + 1,
          'deck': 'lower',
          'seatType': col == 'A' || col == 'D' ? 'window' : 'aisle',
          'pricePkr': sc['farePkr'] ?? 950,
          'status': booked.contains(numStr) ? 'booked' : 'available',
        };
      });
      return _ok(options, {'seats': seats});
    }
    if (path == '/bookings/bus' && method == 'POST') {
      final scId = body['scheduleId']?.toString() ?? '';
      final scIdx = _schedules.indexWhere((s) => s['_id'] == scId);
      if (scIdx < 0) return _err(options, 'Schedule not found.', 404, 'SCHEDULE_NOT_FOUND');
      final sc = _schedules[scIdx];
      final reqSeats = List<String>.from(body['seatNumbers'] as List? ?? ['1C']);
      final bookedList = List<String>.from(sc['bookedSeatsList'] as List? ?? []);
      for (final s in reqSeats) {
        if (!bookedList.contains(s)) bookedList.add(s);
      }
      sc['bookedSeatsList'] = bookedList;
      final total = reqSeats.length * ((sc['farePkr'] as int?) ?? 950);
      final payNow = body['paymentMethod'] == 'cash_counter';
      final booking = {
        '_id': 'bb-${++_seqCounter}',
        'adda': sc['adda'],
        'stand': sc['stand'],
        'schedule': scId,
        'bookingReference': 'MRD-BUS-$_seqCounter',
        'seatNumbers': reqSeats,
        'passengers': body['passengers'] ?? [],
        'contactPhone': body['contactPhone'] ?? '+923001112244',
        'contactEmail': body['contactEmail'] ?? 'counter@mardanadda.pk',
        'totalPkr': total,
        'status': 'confirmed',
        'paymentStatus': payNow ? 'paid' : 'pending',
        'createdAt': DateTime.now().toIso8601String(),
      };
      _busBookings.insert(0, booking);
      return _ok(options, {'booking': _hydrateBusBooking(booking)}, statusCode: 201);
    }
    if (path == '/cars' && method == 'GET') {
      return _ok(options, {'cars': _scopedList(_cars)});
    }
    if (path.startsWith('/cars/') && method == 'GET') {
      final id = path.split('/').last;
      final car = _findById(_cars, id);
      return _ok(options, {'car': car.isEmpty ? _cars.first : car});
    }
    if (path == '/bookings/car' && method == 'POST') {
      final carId = body['carId']?.toString() ?? _cars.first['_id'].toString();
      final car = _findById(_cars, carId);
      final total = ((car['withDriverDailyRatePkr'] as int?) ?? 8500);
      final booking = {
        '_id': 'cb-${++_seqCounter}',
        'adda': car['adda'] ?? currentAddaId,
        'stand': car['stand'],
        'car': carId,
        'bookingReference': 'MRD-CAR-$_seqCounter',
        'driverOption': body['driverOption'] ?? 'with_driver',
        'pickupCity': body['pickupCity'] ?? 'Mardan',
        'pickupLocation': body['pickupLocation'] ?? 'Mardan General Adda',
        'totalDays': 1,
        'totalPkr': total,
        'status': 'confirmed',
        'paymentStatus': body['paymentMethod'] == 'cash_counter' ? 'paid' : 'pending',
        'pickupDateTime': body['pickupDateTime'] ?? DateTime.now().toIso8601String(),
        'dropoffDateTime': body['dropoffDateTime'] ?? DateTime.now().add(const Duration(days: 1)).toIso8601String(),
        'createdAt': DateTime.now().toIso8601String(),
      };
      _carBookings.insert(0, booking);
      return _ok(options, {'booking': _hydrateCarBooking(booking)}, statusCode: 201);
    }
    if (path.startsWith('/bookings/') && path.endsWith('/confirm-payment') && method == 'POST') {
      final id = path.split('/')[2];
      final bIdx = _busBookings.indexWhere((b) => b['_id'] == id);
      if (bIdx >= 0) {
        _busBookings[bIdx]['paymentStatus'] = 'paid';
        return _ok(options, {'booking': _hydrateBusBooking(_busBookings[bIdx])});
      }
      final cIdx = _carBookings.indexWhere((c) => c['_id'] == id);
      if (cIdx >= 0) {
        _carBookings[cIdx]['paymentStatus'] = 'paid';
        return _ok(options, {'booking': _hydrateCarBooking(_carBookings[cIdx])});
      }
    }
    if (path == '/bookings/my' && method == 'GET') {
      return _ok(options, {
        'busBookings': _scopedList(_busBookings).map(_hydrateBusBooking).toList(),
        'carBookings': _scopedList(_carBookings).map(_hydrateCarBooking).toList(),
      });
    }

    return _ok(options, {});
  }
}
