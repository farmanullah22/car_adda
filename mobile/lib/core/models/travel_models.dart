class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String avatarUrl;
  final String city;
  final String cnicLast4;
  final String licenseNumber;
  final String assignedVehicle;
  final String addaId;
  final String addaName;
  final String addaCode;
  final String standId;
  final String standName;
  final String standCode;
  final String approvalStatus;
  final bool isActive;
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
    this.licenseNumber = '',
    this.assignedVehicle = '',
    this.addaId = '',
    this.addaName = '',
    this.addaCode = '',
    this.standId = '',
    this.standName = '',
    this.standCode = '',
    this.approvalStatus = 'approved',
    this.isActive = true,
    required this.savedPaymentMethods,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final addaMap = json['adda'] is Map<String, dynamic> ? json['adda'] as Map<String, dynamic> : null;
    final standMap = json['stand'] is Map<String, dynamic> ? json['stand'] as Map<String, dynamic> : null;
    return AppUser(
      id: json['_id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      role: json['role']?.toString() ?? 'monshi',
      avatarUrl: json['avatarUrl']?.toString() ?? '',
      city: json['city']?.toString() ?? 'Mardan',
      cnicLast4: json['cnicLast4']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      assignedVehicle: json['assignedVehicle']?.toString() ?? '',
      addaId: addaMap?['_id']?.toString() ?? json['adda']?.toString() ?? '',
      addaName: addaMap?['name']?.toString() ?? '',
      addaCode: addaMap?['code']?.toString() ?? '',
      standId: standMap?['_id']?.toString() ?? json['stand']?.toString() ?? '',
      standName: standMap?['name']?.toString() ?? '',
      standCode: standMap?['code']?.toString() ?? '',
      approvalStatus: json['approvalStatus']?.toString() ?? 'approved',
      isActive: json['isActive'] != false,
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
  final String vehicleModel;
  final String layoutType;
  final int totalSeats;
  final List<String> amenities;
  final List<String> images;
  final String primaryImage;
  final String description;
  final String cancellationPolicy;
  final String approvalStatus;
  final String standId;
  final String standName;
  final String ownerDriverId;
  final String ownerDriverName;
  final String ownerDriverPhone;
  final double rating;
  final int reviewCount;

  BusModel({
    required this.id,
    this.company,
    required this.name,
    required this.registrationNumber,
    required this.busType,
    this.vehicleModel = '',
    required this.layoutType,
    required this.totalSeats,
    required this.amenities,
    required this.images,
    required this.primaryImage,
    required this.description,
    required this.cancellationPolicy,
    this.approvalStatus = 'approved',
    this.standId = '',
    this.standName = '',
    this.ownerDriverId = '',
    this.ownerDriverName = '',
    this.ownerDriverPhone = '',
    required this.rating,
    required this.reviewCount,
  });

  factory BusModel.fromJson(Map<String, dynamic> json) {
    final standMap = json['stand'] is Map<String, dynamic> ? json['stand'] as Map<String, dynamic> : null;
    final drvMap = json['ownerDriver'] is Map<String, dynamic> ? json['ownerDriver'] as Map<String, dynamic> : null;
    return BusModel(
      id: json['_id']?.toString() ?? '',
      company: json['company'] is Map<String, dynamic>
          ? BusCompanyModel.fromJson(json['company'] as Map<String, dynamic>)
          : null,
      name: json['name']?.toString() ?? '',
      registrationNumber: json['registrationNumber']?.toString() ?? '',
      busType: json['busType']?.toString() ?? 'Standard',
      vehicleModel: json['vehicleModel']?.toString() ?? '',
      layoutType: json['layoutType']?.toString() ?? 'standard_2x2',
      totalSeats: (json['totalSeats'] as num?)?.toInt() ?? 40,
      amenities: (json['amenities'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      images: (json['images'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      primaryImage: json['primaryImage']?.toString() ?? 'asset:luxury_coach',
      description: json['description']?.toString() ?? '',
      cancellationPolicy: json['cancellationPolicy']?.toString() ?? '',
      approvalStatus: json['approvalStatus']?.toString() ?? 'approved',
      standId: standMap?['_id']?.toString() ?? json['stand']?.toString() ?? '',
      standName: standMap?['name']?.toString() ?? '',
      ownerDriverId: drvMap?['_id']?.toString() ?? json['ownerDriver']?.toString() ?? '',
      ownerDriverName: drvMap?['fullName']?.toString() ?? '',
      ownerDriverPhone: drvMap?['phone']?.toString() ?? '',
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
  final int bookedSeats;
  final int startingPricePkr;
  final bool isFeatured;
  final String status;
  final int queueNumber;
  final int addaCommissionPkr;
  final String driverId;
  final String driverName;
  final String driverPhone;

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
    this.bookedSeats = 0,
    required this.startingPricePkr,
    required this.isFeatured,
    this.status = 'scheduled',
    this.queueNumber = 1,
    this.addaCommissionPkr = 300,
    this.driverId = '',
    this.driverName = '',
    this.driverPhone = '',
  });

  factory BusScheduleModel.fromJson(Map<String, dynamic> json) {
    final basePrice = (json['basePricePkr'] as num?)?.toInt() ?? 1500;
    final busMap = json['bus'] is Map<String, dynamic> ? json['bus'] as Map<String, dynamic> : <String, dynamic>{};
    final routeMap = json['route'] is Map<String, dynamic> ? json['route'] as Map<String, dynamic> : <String, dynamic>{};
    final driverMap = json['driver'] is Map<String, dynamic> ? json['driver'] as Map<String, dynamic> : null;
    final busObj = BusModel.fromJson(busMap);
    final total = (json['totalSeats'] as num?)?.toInt() ?? busObj.totalSeats;
    final avail = (json['availableSeats'] as num?)?.toInt() ?? busObj.totalSeats;
    final booked = (json['bookedSeats'] as num?)?.toInt() ?? (total - avail).clamp(0, total);

    return BusScheduleModel(
      id: json['_id']?.toString() ?? '',
      bus: busObj,
      route: BusRouteModel.fromJson(routeMap),
      departureTime: DateTime.tryParse(json['departureTime']?.toString() ?? '') ?? DateTime.now(),
      arrivalTime: DateTime.tryParse(json['arrivalTime']?.toString() ?? '') ?? DateTime.now(),
      basePricePkr: basePrice,
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.05,
      serviceChargePkr: (json['serviceChargePkr'] as num?)?.toInt() ?? 150,
      availableSeats: avail,
      totalSeats: total,
      bookedSeats: booked,
      startingPricePkr: (json['startingPricePkr'] as num?)?.toInt() ?? basePrice,
      isFeatured: json['isFeatured'] == true,
      status: json['status']?.toString() ?? 'scheduled',
      queueNumber: (json['queueNumber'] as num?)?.toInt() ?? 1,
      addaCommissionPkr: (json['addaCommissionPkr'] as num?)?.toInt() ?? 300,
      driverId: driverMap?['_id']?.toString() ?? json['driver']?.toString() ?? '',
      driverName: driverMap?['fullName']?.toString() ?? '',
      driverPhone: driverMap?['phone']?.toString() ?? '',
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
  final String registrationNumber;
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
    this.registrationNumber = '',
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
      registrationNumber: json['registrationNumber']?.toString() ?? '',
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
  final String contactName;
  final String contactPhone;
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
    this.contactName = '',
    this.contactPhone = '',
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
      contactName: json['contactName']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString() ?? '',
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

class TripExpenseModel {
  final String id;
  final String driverName;
  final String driverPhone;
  final String vehicleLabel;
  final String routeLabel;
  final String standName;
  final String category;
  final int amountPkr;
  final String notes;
  final String status;
  final String expenseTime;
  final String receiptImageUrl;
  final DateTime expenseDate;
  final DateTime createdAt;

  TripExpenseModel({
    required this.id,
    required this.driverName,
    required this.driverPhone,
    required this.vehicleLabel,
    required this.routeLabel,
    this.standName = '',
    required this.category,
    required this.amountPkr,
    required this.notes,
    required this.status,
    this.expenseTime = '',
    this.receiptImageUrl = '',
    DateTime? expenseDate,
    required this.createdAt,
  }) : expenseDate = expenseDate ?? createdAt;

  factory TripExpenseModel.fromJson(Map<String, dynamic> json) {
    final driverMap = json['driver'] is Map<String, dynamic> ? json['driver'] as Map<String, dynamic> : null;
    final schedMap = json['schedule'] is Map<String, dynamic> ? json['schedule'] as Map<String, dynamic> : null;
    final routeMap = schedMap?['route'] is Map<String, dynamic> ? schedMap!['route'] as Map<String, dynamic> : null;
    final busMap = schedMap?['bus'] is Map<String, dynamic> ? schedMap!['bus'] as Map<String, dynamic> : null;
    final standMap = json['stand'] is Map<String, dynamic> ? json['stand'] as Map<String, dynamic> : null;
    final routeText = routeMap != null ? '${routeMap['originCity']} → ${routeMap['destinationCity']}' : '';
    final created = DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now();

    return TripExpenseModel(
      id: json['_id']?.toString() ?? '',
      driverName: driverMap?['fullName']?.toString() ?? '',
      driverPhone: driverMap?['phone']?.toString() ?? '',
      vehicleLabel: (json['vehicleLabel']?.toString().isNotEmpty == true)
          ? json['vehicleLabel'].toString()
          : (busMap?['registrationNumber']?.toString() ?? ''),
      routeLabel: routeText,
      standName: standMap?['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'fuel',
      amountPkr: (json['amountPkr'] as num?)?.toInt() ?? 0,
      notes: json['notes']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      expenseTime: json['expenseTime']?.toString() ?? '',
      receiptImageUrl: json['receiptImageUrl']?.toString() ?? '',
      expenseDate: DateTime.tryParse(json['expenseDate']?.toString() ?? '') ?? created,
      createdAt: created,
    );
  }
}

class ManifestPassengerModel {
  final String bookingId;
  final String bookingCode;
  final String seatNumber;
  final String name;
  final String phone;
  final String gender;
  final String paymentStatus;
  final int totalPkr;

  ManifestPassengerModel({
    required this.bookingId,
    required this.bookingCode,
    required this.seatNumber,
    required this.name,
    required this.phone,
    required this.gender,
    required this.paymentStatus,
    required this.totalPkr,
  });

  factory ManifestPassengerModel.fromJson(Map<String, dynamic> json) {
    return ManifestPassengerModel(
      bookingId: json['bookingId']?.toString() ?? '',
      bookingCode: json['bookingCode']?.toString() ?? '',
      seatNumber: json['seatNumber']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      gender: json['gender']?.toString() ?? 'Male',
      paymentStatus: json['paymentStatus']?.toString() ?? 'pending_counter',
      totalPkr: (json['totalPkr'] as num?)?.toInt() ?? 0,
    );
  }
}

class ManagementSummaryModel {
  final int totalRevenuePkr;
  final int todayRevenuePkr;
  final int totalCommissionPkr;
  final int totalExpensesPkr;
  final int todayExpensesPkr;
  final int netRevenuePkr;
  final int todayNetProfitPkr;
  final int activeBuses;
  final int activeCars;
  final int activeRoutes;
  final int totalBusStands;
  final int totalSchedules;
  final int totalBookings;
  final int pendingExpensesCount;
  final int pendingStaffCount;
  final int pendingVehiclesCount;
  final int pendingSettlementsCount;
  final int managersCount;
  final int monshisCount;
  final int driversCount;

  ManagementSummaryModel({
    required this.totalRevenuePkr,
    this.todayRevenuePkr = 0,
    required this.totalCommissionPkr,
    required this.totalExpensesPkr,
    this.todayExpensesPkr = 0,
    required this.netRevenuePkr,
    this.todayNetProfitPkr = 0,
    required this.activeBuses,
    required this.activeCars,
    required this.activeRoutes,
    this.totalBusStands = 0,
    required this.totalSchedules,
    required this.totalBookings,
    required this.pendingExpensesCount,
    this.pendingStaffCount = 0,
    this.pendingVehiclesCount = 0,
    this.pendingSettlementsCount = 0,
    required this.managersCount,
    required this.monshisCount,
    required this.driversCount,
  });

  factory ManagementSummaryModel.fromJson(Map<String, dynamic> json) {
    final staff = json['staffCounts'] is Map<String, dynamic> ? json['staffCounts'] as Map<String, dynamic> : {};
    return ManagementSummaryModel(
      totalRevenuePkr: (json['totalRevenuePkr'] as num?)?.toInt() ?? 0,
      todayRevenuePkr: (json['todayRevenuePkr'] as num?)?.toInt() ?? 0,
      totalCommissionPkr: (json['totalCommissionPkr'] as num?)?.toInt() ?? 0,
      totalExpensesPkr: (json['totalExpensesPkr'] as num?)?.toInt() ?? 0,
      todayExpensesPkr: (json['todayExpensesPkr'] as num?)?.toInt() ?? 0,
      netRevenuePkr: (json['netRevenuePkr'] as num?)?.toInt() ?? 0,
      todayNetProfitPkr: (json['todayNetProfitPkr'] as num?)?.toInt() ?? 0,
      activeBuses: (json['activeBuses'] as num?)?.toInt() ?? 0,
      activeCars: (json['activeCars'] as num?)?.toInt() ?? 0,
      activeRoutes: (json['activeRoutes'] as num?)?.toInt() ?? 0,
      totalBusStands: (json['totalBusStands'] as num?)?.toInt() ?? 0,
      totalSchedules: (json['totalSchedules'] as num?)?.toInt() ?? 0,
      totalBookings: (json['totalBookings'] as num?)?.toInt() ?? 0,
      pendingExpensesCount: (json['pendingExpensesCount'] as num?)?.toInt() ?? 0,
      pendingStaffCount: (json['pendingStaffCount'] as num?)?.toInt() ?? 0,
      pendingVehiclesCount: (json['pendingVehiclesCount'] as num?)?.toInt() ?? 0,
      pendingSettlementsCount: (json['pendingSettlementsCount'] as num?)?.toInt() ?? 0,
      managersCount: (staff['manager'] as num?)?.toInt() ?? 0,
      monshisCount: (staff['monshi'] as num?)?.toInt() ?? 0,
      driversCount: (staff['driver'] as num?)?.toInt() ?? 0,
    );
  }
}

class RoznamchaSummaryModel {
  final String dateKey;
  final int busRevenuePkr;
  final int carRevenuePkr;
  final int totalCollectionPkr;
  final int addaCommissionPkr;
  final int approvedExpensesPkr;
  final int netCashHandoverPkr;
  final int busBookingsCount;
  final int carBookingsCount;

  RoznamchaSummaryModel({
    required this.dateKey,
    required this.busRevenuePkr,
    required this.carRevenuePkr,
    required this.totalCollectionPkr,
    required this.addaCommissionPkr,
    required this.approvedExpensesPkr,
    required this.netCashHandoverPkr,
    required this.busBookingsCount,
    required this.carBookingsCount,
  });

  factory RoznamchaSummaryModel.fromJson(Map<String, dynamic> json) {
    return RoznamchaSummaryModel(
      dateKey: json['dateKey']?.toString() ?? '',
      busRevenuePkr: (json['busRevenuePkr'] as num?)?.toInt() ?? 0,
      carRevenuePkr: (json['carRevenuePkr'] as num?)?.toInt() ?? 0,
      totalCollectionPkr: (json['totalCollectionPkr'] as num?)?.toInt() ?? 0,
      addaCommissionPkr: (json['addaCommissionPkr'] as num?)?.toInt() ?? 0,
      approvedExpensesPkr: (json['approvedExpensesPkr'] as num?)?.toInt() ?? 0,
      netCashHandoverPkr: (json['netCashHandoverPkr'] as num?)?.toInt() ?? 0,
      busBookingsCount: (json['busBookingsCount'] as num?)?.toInt() ?? 0,
      carBookingsCount: (json['carBookingsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class DailyClosingModel {
  final String id;
  final String dateKey;
  final String closedByName;
  final String verifiedByName;
  final int totalCollectionPkr;
  final int addaCommissionPkr;
  final int approvedExpensesPkr;
  final int netCashHandoverPkr;
  final int cashCountedPkr;
  final int variancePkr;
  final String notes;
  final String status;
  final DateTime createdAt;

  DailyClosingModel({
    required this.id,
    required this.dateKey,
    required this.closedByName,
    required this.verifiedByName,
    required this.totalCollectionPkr,
    required this.addaCommissionPkr,
    required this.approvedExpensesPkr,
    required this.netCashHandoverPkr,
    required this.cashCountedPkr,
    required this.variancePkr,
    required this.notes,
    required this.status,
    required this.createdAt,
  });

  factory DailyClosingModel.fromJson(Map<String, dynamic> json) {
    final closedMap = json['closedBy'] is Map<String, dynamic> ? json['closedBy'] as Map<String, dynamic> : null;
    final verifiedMap = json['verifiedBy'] is Map<String, dynamic> ? json['verifiedBy'] as Map<String, dynamic> : null;
    return DailyClosingModel(
      id: json['_id']?.toString() ?? '',
      dateKey: json['dateKey']?.toString() ?? '',
      closedByName: closedMap?['fullName']?.toString() ?? '',
      verifiedByName: verifiedMap?['fullName']?.toString() ?? '',
      totalCollectionPkr: (json['totalCollectionPkr'] as num?)?.toInt() ?? 0,
      addaCommissionPkr: (json['addaCommissionPkr'] as num?)?.toInt() ?? 0,
      approvedExpensesPkr: (json['approvedExpensesPkr'] as num?)?.toInt() ?? 0,
      netCashHandoverPkr: (json['netCashHandoverPkr'] as num?)?.toInt() ?? 0,
      cashCountedPkr: (json['cashCountedPkr'] as num?)?.toInt() ?? 0,
      variancePkr: (json['variancePkr'] as num?)?.toInt() ?? 0,
      notes: json['notes']?.toString() ?? '',
      status: json['status']?.toString() ?? 'submitted',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class TripSettlementModel {
  final String id;
  final String scheduleId;
  final int queueNumber;
  final DateTime departureTime;
  final String scheduleStatus;
  final String originCity;
  final String destinationCity;
  final String busName;
  final String busReg;
  final String driverName;
  final int grossFarePkr;
  final int addaCommissionPkr;
  final int driverExpensesPkr;
  final int netDriverPayoutPkr;
  final String status;
  final String notes;
  final String settledByName;

  TripSettlementModel({
    required this.id,
    required this.scheduleId,
    required this.queueNumber,
    required this.departureTime,
    required this.scheduleStatus,
    required this.originCity,
    required this.destinationCity,
    required this.busName,
    required this.busReg,
    required this.driverName,
    required this.grossFarePkr,
    required this.addaCommissionPkr,
    required this.driverExpensesPkr,
    required this.netDriverPayoutPkr,
    required this.status,
    required this.notes,
    required this.settledByName,
  });

  factory TripSettlementModel.fromJson(Map<String, dynamic> json) {
    final route = json['route'] is Map<String, dynamic> ? json['route'] as Map<String, dynamic> : null;
    final bus = json['bus'] is Map<String, dynamic> ? json['bus'] as Map<String, dynamic> : null;
    final driver = json['driver'] is Map<String, dynamic> ? json['driver'] as Map<String, dynamic> : null;

    return TripSettlementModel(
      id: json['_id']?.toString() ?? '',
      scheduleId: json['scheduleId']?.toString() ?? '',
      queueNumber: (json['queueNumber'] as num?)?.toInt() ?? 1,
      departureTime: DateTime.tryParse(json['departureTime']?.toString() ?? '') ?? DateTime.now(),
      scheduleStatus: json['scheduleStatus']?.toString() ?? 'scheduled',
      originCity: route?['originCity']?.toString() ?? '',
      destinationCity: route?['destinationCity']?.toString() ?? '',
      busName: bus?['name']?.toString() ?? '',
      busReg: bus?['registrationNumber']?.toString() ?? '',
      driverName: driver?['fullName']?.toString() ?? '',
      grossFarePkr: (json['grossFarePkr'] as num?)?.toInt() ?? 0,
      addaCommissionPkr: (json['addaCommissionPkr'] as num?)?.toInt() ?? 0,
      driverExpensesPkr: (json['driverExpensesPkr'] as num?)?.toInt() ?? 0,
      netDriverPayoutPkr: (json['netDriverPayoutPkr'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'pending',
      notes: json['notes']?.toString() ?? '',
      settledByName: json['settledByName']?.toString() ?? '',
    );
  }
}

class ChatContactModel {
  final String id;
  final String fullName;
  final String role;
  final String phone;
  final String assignedVehicle;
  final String licenseNumber;
  final String addaName;
  final String standName;
  final bool online;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  ChatContactModel({
    required this.id,
    required this.fullName,
    required this.role,
    required this.phone,
    this.assignedVehicle = '',
    this.licenseNumber = '',
    this.addaName = '',
    this.standName = '',
    this.online = false,
    this.lastMessage = '',
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  factory ChatContactModel.fromJson(Map<String, dynamic> json) {
    return ChatContactModel(
      id: json['_id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      role: json['role']?.toString() ?? 'driver',
      phone: json['phone']?.toString() ?? '',
      assignedVehicle: json['assignedVehicle']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      addaName: json['addaName']?.toString() ?? '',
      standName: json['standName']?.toString() ?? '',
      online: json['online'] == true,
      lastMessage: json['lastMessage']?.toString() ?? '',
      lastMessageAt: json['lastMessageAt'] != null
          ? DateTime.tryParse(json['lastMessageAt'].toString())
          : null,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class ChatMessageModel {
  final String id;
  final String senderId;
  final String recipientId;
  final String text;
  final bool isRead;
  final DateTime createdAt;

  ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.text,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['_id']?.toString() ?? '',
      senderId: json['sender']?.toString() ?? '',
      recipientId: json['recipient']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      isRead: json['isRead'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class StandModel {
  final String id;
  final String name;
  final String code;
  final String location;
  final String description;
  final String status;
  final int monshisCount;
  final int driversCount;
  final int vehiclesCount;
  final int activeQueuesCount;
  final int revenuePkr;
  final int expensesPkr;
  final int netProfitPkr;

  StandModel({
    required this.id,
    required this.name,
    required this.code,
    this.location = '',
    this.description = '',
    this.status = 'active',
    this.monshisCount = 0,
    this.driversCount = 0,
    this.vehiclesCount = 0,
    this.activeQueuesCount = 0,
    this.revenuePkr = 0,
    this.expensesPkr = 0,
    this.netProfitPkr = 0,
  });

  factory StandModel.fromJson(Map<String, dynamic> json) {
    return StandModel(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      monshisCount: (json['monshisCount'] as num?)?.toInt() ?? 0,
      driversCount: (json['driversCount'] as num?)?.toInt() ?? 0,
      vehiclesCount: (json['vehiclesCount'] as num?)?.toInt() ?? 0,
      activeQueuesCount: (json['activeQueuesCount'] as num?)?.toInt() ?? 0,
      revenuePkr: (json['revenuePkr'] as num?)?.toInt() ?? 0,
      expensesPkr: (json['expensesPkr'] as num?)?.toInt() ?? 0,
      netProfitPkr: (json['netProfitPkr'] as num?)?.toInt() ?? 0,
    );
  }
}

class ChartPointModel {
  final String label;
  final int revenue;
  final int expenses;

  ChartPointModel({required this.label, required this.revenue, required this.expenses});

  factory ChartPointModel.fromJson(Map<String, dynamic> json) {
    return ChartPointModel(
      label: json['label']?.toString() ?? json['name']?.toString() ?? '',
      revenue: (json['revenue'] as num?)?.toInt() ?? 0,
      expenses: (json['expenses'] as num?)?.toInt() ?? 0,
    );
  }
}

class ActivityLogModel {
  final String id;
  final String actorName;
  final String actorRole;
  final String action;
  final String summary;
  final String standName;
  final DateTime createdAt;

  ActivityLogModel({
    required this.id,
    required this.actorName,
    required this.actorRole,
    required this.action,
    required this.summary,
    this.standName = '',
    required this.createdAt,
  });

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    final st = json['stand'] is Map<String, dynamic> ? json['stand'] as Map<String, dynamic> : null;
    return ActivityLogModel(
      id: json['_id']?.toString() ?? '',
      actorName: json['actorName']?.toString() ?? 'System',
      actorRole: json['actorRole']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
      standName: st?['name']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
