class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String avatarUrl;
  final String city;
  final String cnicLast4;
  final List<SavedPaymentMethod> savedPaymentMethods;

  AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.avatarUrl,
    required this.city,
    required this.cnicLast4,
    required this.savedPaymentMethods,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['_id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      role: json['role']?.toString() ?? 'customer',
      avatarUrl: json['avatarUrl']?.toString() ?? '',
      city: json['city']?.toString() ?? 'Peshawar',
      cnicLast4: json['cnicLast4']?.toString() ?? '',
      savedPaymentMethods: (json['savedPaymentMethods'] as List<dynamic>? ?? [])
          .map((e) => SavedPaymentMethod.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SavedPaymentMethod {
  final String id;
  final String type;
  final String label;
  final String maskedIdentifier;
  final bool isDefault;

  SavedPaymentMethod({
    required this.id,
    required this.type,
    required this.label,
    required this.maskedIdentifier,
    required this.isDefault,
  });

  factory SavedPaymentMethod.fromJson(Map<String, dynamic> json) {
    return SavedPaymentMethod(
      id: json['_id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'cash_counter',
      label: json['label']?.toString() ?? '',
      maskedIdentifier: json['maskedIdentifier']?.toString() ?? '',
      isDefault: json['isDefault'] == true,
    );
  }
}

class BusCompanyModel {
  final String id;
  final String name;
  final String code;
  final String description;
  final String contactPhone;
  final double rating;

  BusCompanyModel({
    required this.id,
    required this.name,
    required this.code,
    required this.description,
    required this.contactPhone,
    required this.rating,
  });

  factory BusCompanyModel.fromJson(Map<String, dynamic> json) {
    return BusCompanyModel(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Transit Partner',
      code: json['code']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
    );
  }
}

class BusModel {
  final String id;
  final BusCompanyModel? company;
  final String name;
  final String registrationNumber;
  final String busType;
  final String layoutType;
  final int totalSeats;
  final List<String> amenities;
  final List<String> images;
  final String primaryImage;
  final String description;
  final String cancellationPolicy;
  final double rating;
  final int reviewCount;

  BusModel({
    required this.id,
    this.company,
    required this.name,
    required this.registrationNumber,
    required this.busType,
    required this.layoutType,
    required this.totalSeats,
    required this.amenities,
    required this.images,
    required this.primaryImage,
    required this.description,
    required this.cancellationPolicy,
    required this.rating,
    required this.reviewCount,
  });

  factory BusModel.fromJson(Map<String, dynamic> json) {
    return BusModel(
      id: json['_id']?.toString() ?? '',
      company: json['company'] is Map<String, dynamic>
          ? BusCompanyModel.fromJson(json['company'] as Map<String, dynamic>)
          : null,
      name: json['name']?.toString() ?? '',
      registrationNumber: json['registrationNumber']?.toString() ?? '',
      busType: json['busType']?.toString() ?? 'Standard',
      layoutType: json['layoutType']?.toString() ?? 'standard_2x2',
      totalSeats: (json['totalSeats'] as num?)?.toInt() ?? 40,
      amenities: (json['amenities'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      images: (json['images'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      primaryImage: json['primaryImage']?.toString() ?? 'asset:luxury_coach',
      description: json['description']?.toString() ?? '',
      cancellationPolicy: json['cancellationPolicy']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.6,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class BusRouteModel {
  final String id;
  final String originCity;
  final String destinationCity;
  final String originTerminal;
  final String destinationTerminal;
  final int distanceKm;
  final int estimatedDurationMinutes;

  BusRouteModel({
    required this.id,
    required this.originCity,
    required this.destinationCity,
    required this.originTerminal,
    required this.destinationTerminal,
    required this.distanceKm,
    required this.estimatedDurationMinutes,
  });

  factory BusRouteModel.fromJson(Map<String, dynamic> json) {
    return BusRouteModel(
      id: json['_id']?.toString() ?? '',
      originCity: json['originCity']?.toString() ?? '',
      destinationCity: json['destinationCity']?.toString() ?? '',
      originTerminal: json['originTerminal']?.toString() ?? '',
      destinationTerminal: json['destinationTerminal']?.toString() ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toInt() ?? 0,
      estimatedDurationMinutes: (json['estimatedDurationMinutes'] as num?)?.toInt() ?? 120,
    );
  }
}

class BusScheduleModel {
  final String id;
  final BusModel bus;
  final BusRouteModel route;
  final DateTime departureTime;
  final DateTime arrivalTime;
  final int basePricePkr;
  final double taxRate;
  final int serviceChargePkr;
  final int availableSeats;
  final int totalSeats;
  final int startingPricePkr;
  final bool isFeatured;

  BusScheduleModel({
    required this.id,
    required this.bus,
    required this.route,
    required this.departureTime,
    required this.arrivalTime,
    required this.basePricePkr,
    required this.taxRate,
    required this.serviceChargePkr,
    required this.availableSeats,
    required this.totalSeats,
    required this.startingPricePkr,
    required this.isFeatured,
  });

  factory BusScheduleModel.fromJson(Map<String, dynamic> json) {
    final basePrice = (json['basePricePkr'] as num?)?.toInt() ?? 1500;
    final busMap = json['bus'] is Map<String, dynamic> ? json['bus'] as Map<String, dynamic> : <String, dynamic>{};
    final routeMap = json['route'] is Map<String, dynamic> ? json['route'] as Map<String, dynamic> : <String, dynamic>{};
    final busObj = BusModel.fromJson(busMap);

    return BusScheduleModel(
      id: json['_id']?.toString() ?? '',
      bus: busObj,
      route: BusRouteModel.fromJson(routeMap),
      departureTime: DateTime.tryParse(json['departureTime']?.toString() ?? '') ?? DateTime.now(),
      arrivalTime: DateTime.tryParse(json['arrivalTime']?.toString() ?? '') ?? DateTime.now(),
      basePricePkr: basePrice,
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.05,
      serviceChargePkr: (json['serviceChargePkr'] as num?)?.toInt() ?? 150,
      availableSeats: (json['availableSeats'] as num?)?.toInt() ?? busObj.totalSeats,
      totalSeats: (json['totalSeats'] as num?)?.toInt() ?? busObj.totalSeats,
      startingPricePkr: (json['startingPricePkr'] as num?)?.toInt() ?? basePrice,
      isFeatured: json['isFeatured'] == true,
    );
  }
}

class BusSeatModel {
  final String id;
  final String seatNumber;
  final String deck;
  final String seatType;
  final int row;
  final int column;
  final int pricePkr;
  final String status;

  BusSeatModel({
    required this.id,
    required this.seatNumber,
    required this.deck,
    required this.seatType,
    required this.row,
    required this.column,
    required this.pricePkr,
    required this.status,
  });

  factory BusSeatModel.fromJson(Map<String, dynamic> json) {
    return BusSeatModel(
      id: json['_id']?.toString() ?? '',
      seatNumber: json['seatNumber']?.toString() ?? '',
      deck: json['deck']?.toString() ?? 'lower',
      seatType: json['seatType']?.toString() ?? 'window',
      row: (json['row'] as num?)?.toInt() ?? 1,
      column: (json['column'] as num?)?.toInt() ?? 1,
      pricePkr: (json['pricePkr'] as num?)?.toInt() ?? 1500,
      status: json['status']?.toString() ?? 'available',
    );
  }
}

class CarModel {
  final String id;
  final String name;
  final String brand;
  final String model;
  final int year;
  final String category;
  final String transmission;
  final String fuelType;
  final int passengerCapacity;
  final int luggageCapacity;
  final bool acAvailable;
  final int pricePerDayPkr;
  final bool driverAvailable;
  final bool selfDriveEligible;
  final int driverFeePerDayPkr;
  final String city;
  final List<String> images;
  final String primaryImage;
  final List<String> includedServices;
  final Map<String, dynamic> specs;
  final String termsAndConditions;
  final double rating;
  final int reviewCount;
  final bool isFeatured;

  CarModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.model,
    required this.year,
    required this.category,
    required this.transmission,
    required this.fuelType,
    required this.passengerCapacity,
    required this.luggageCapacity,
    required this.acAvailable,
    required this.pricePerDayPkr,
    required this.driverAvailable,
    required this.selfDriveEligible,
    required this.driverFeePerDayPkr,
    required this.city,
    required this.images,
    required this.primaryImage,
    required this.includedServices,
    required this.specs,
    required this.termsAndConditions,
    required this.rating,
    required this.reviewCount,
    required this.isFeatured,
  });

  factory CarModel.fromJson(Map<String, dynamic> json) {
    return CarModel(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      brand: json['brand']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      year: (json['year'] as num?)?.toInt() ?? 2025,
      category: json['category']?.toString() ?? 'Sedan',
      transmission: json['transmission']?.toString() ?? 'Automatic',
      fuelType: json['fuelType']?.toString() ?? 'Petrol',
      passengerCapacity: (json['passengerCapacity'] as num?)?.toInt() ?? 4,
      luggageCapacity: (json['luggageCapacity'] as num?)?.toInt() ?? 2,
      acAvailable: json['acAvailable'] != false,
      pricePerDayPkr: (json['pricePerDayPkr'] as num?)?.toInt() ?? 5000,
      driverAvailable: json['driverAvailable'] != false,
      selfDriveEligible: json['selfDriveEligible'] != false,
      driverFeePerDayPkr: (json['driverFeePerDayPkr'] as num?)?.toInt() ?? 2500,
      city: json['city']?.toString() ?? 'Islamabad',
      images: (json['images'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      primaryImage: json['primaryImage']?.toString() ?? 'asset:sedan_car',
      includedServices: (json['includedServices'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      specs: json['specs'] is Map<String, dynamic> ? json['specs'] as Map<String, dynamic> : {},
      termsAndConditions: json['termsAndConditions']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.7,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      isFeatured: json['isFeatured'] == true,
    );
  }
}

class ReviewModel {
  final String id;
  final String authorName;
  final int rating;
  final String title;
  final String comment;
  final DateTime createdAt;

  ReviewModel({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.title,
    required this.comment,
    required this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    final userObj = json['user'];
    final author = userObj is Map<String, dynamic> ? (userObj['fullName']?.toString() ?? 'Traveler') : 'Traveler';
    return ReviewModel(
      id: json['_id']?.toString() ?? '',
      authorName: author,
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      title: json['title']?.toString() ?? '',
      comment: json['comment']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class BusBookingModel {
  final String id;
  final String bookingCode;
  final BusScheduleModel? schedule;
  final List<String> seatNumbers;
  final List<Map<String, dynamic>> passengers;
  final int subtotalPkr;
  final int taxPkr;
  final int serviceChargePkr;
  final int totalPkr;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String qrPayload;
  final DateTime createdAt;

  BusBookingModel({
    required this.id,
    required this.bookingCode,
    this.schedule,
    required this.seatNumbers,
    required this.passengers,
    required this.subtotalPkr,
    required this.taxPkr,
    required this.serviceChargePkr,
    required this.totalPkr,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.qrPayload,
    required this.createdAt,
  });

  factory BusBookingModel.fromJson(Map<String, dynamic> json) {
    return BusBookingModel(
      id: json['_id']?.toString() ?? '',
      bookingCode: json['bookingCode']?.toString() ?? '',
      schedule: json['schedule'] is Map<String, dynamic>
          ? BusScheduleModel.fromJson(json['schedule'] as Map<String, dynamic>)
          : null,
      seatNumbers: (json['seatNumbers'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      passengers: (json['passengers'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      subtotalPkr: (json['subtotalPkr'] as num?)?.toInt() ?? 0,
      taxPkr: (json['taxPkr'] as num?)?.toInt() ?? 0,
      serviceChargePkr: (json['serviceChargePkr'] as num?)?.toInt() ?? 0,
      totalPkr: (json['totalPkr'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'confirmed',
      paymentMethod: json['paymentMethod']?.toString() ?? 'cash_counter',
      paymentStatus: json['paymentStatus']?.toString() ?? 'pending_counter',
      qrPayload: json['qrPayload']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class CarBookingModel {
  final String id;
  final String bookingCode;
  final CarModel? car;
  final String pickupLocation;
  final String destination;
  final DateTime pickupDate;
  final String pickupTime;
  final DateTime returnDate;
  final bool withDriver;
  final int daysCount;
  final int basePricePkr;
  final int driverFeePkr;
  final int taxPkr;
  final int serviceChargePkr;
  final int totalPkr;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String qrPayload;
  final DateTime createdAt;

  CarBookingModel({
    required this.id,
    required this.bookingCode,
    this.car,
    required this.pickupLocation,
    required this.destination,
    required this.pickupDate,
    required this.pickupTime,
    required this.returnDate,
    required this.withDriver,
    required this.daysCount,
    required this.basePricePkr,
    required this.driverFeePkr,
    required this.taxPkr,
    required this.serviceChargePkr,
    required this.totalPkr,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.qrPayload,
    required this.createdAt,
  });

  factory CarBookingModel.fromJson(Map<String, dynamic> json) {
    return CarBookingModel(
      id: json['_id']?.toString() ?? '',
      bookingCode: json['bookingCode']?.toString() ?? '',
      car: json['car'] is Map<String, dynamic> ? CarModel.fromJson(json['car'] as Map<String, dynamic>) : null,
      pickupLocation: json['pickupLocation']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      pickupDate: DateTime.tryParse(json['pickupDate']?.toString() ?? '') ?? DateTime.now(),
      pickupTime: json['pickupTime']?.toString() ?? '09:00 AM',
      returnDate: DateTime.tryParse(json['returnDate']?.toString() ?? '') ?? DateTime.now(),
      withDriver: json['withDriver'] == true,
      daysCount: (json['daysCount'] as num?)?.toInt() ?? 1,
      basePricePkr: (json['basePricePkr'] as num?)?.toInt() ?? 0,
      driverFeePkr: (json['driverFeePkr'] as num?)?.toInt() ?? 0,
      taxPkr: (json['taxPkr'] as num?)?.toInt() ?? 0,
      serviceChargePkr: (json['serviceChargePkr'] as num?)?.toInt() ?? 0,
      totalPkr: (json['totalPkr'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'confirmed',
      paymentMethod: json['paymentMethod']?.toString() ?? 'cash_counter',
      paymentStatus: json['paymentStatus']?.toString() ?? 'pending_counter',
      qrPayload: json['qrPayload']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String category;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'booking',
      isRead: json['isRead'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
