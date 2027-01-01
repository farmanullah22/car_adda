import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/models/travel_models.dart';
import '../../core/network/realtime_service.dart';
import '../../core/providers/app_providers.dart';

class ManagementFilter {
  final String search;
  final String dateFilter; // all | today | week | month
  final String statusFilter; // all | ...

  const ManagementFilter({
    this.search = '',
    this.dateFilter = 'all',
    this.statusFilter = 'all',
  });

  ManagementFilter copyWith({String? search, String? dateFilter, String? statusFilter}) {
    return ManagementFilter(
      search: search ?? this.search,
      dateFilter: dateFilter ?? this.dateFilter,
      statusFilter: statusFilter ?? this.statusFilter,
    );
  }
}

final scheduleFilterProvider = StateProvider<ManagementFilter>((ref) => const ManagementFilter());
final bookingFilterProvider = StateProvider<ManagementFilter>((ref) => const ManagementFilter());
final expenseFilterProvider = StateProvider<ManagementFilter>((ref) => const ManagementFilter());
final vehicleFilterProvider = StateProvider<ManagementFilter>((ref) => const ManagementFilter());

/// Listens to Socket.IO events while authenticated and invalidates impacted Riverpod providers live.
final realtimeSyncProvider = Provider<void>((ref) {
  final svc = ref.watch(realtimeServiceProvider);
  final sub = svc.events.listen((ev) {
    switch (ev.name) {
      case 'chat:message':
      case 'presence:update':
        ref.invalidate(chatContactsProvider);
        final senderId = ev.payload['senderId']?.toString();
        final recipientId = ev.payload['recipientId']?.toString();
        if (senderId != null && senderId.isNotEmpty) ref.invalidate(chatMessagesProvider(senderId));
        if (recipientId != null && recipientId.isNotEmpty) ref.invalidate(chatMessagesProvider(recipientId));
        break;
      case 'queue:assigned':
      case 'queue:updated':
      case 'trip:updated':
        ref.invalidate(managementSchedulesProvider);
        ref.invalidate(monshiDashboardProvider);
        ref.invalidate(driverDashboardProvider);
        ref.invalidate(driverTripsProvider);
        ref.invalidate(managerDashboardProvider);
        ref.invalidate(settlementsProvider);
        break;
      case 'expense:submitted':
      case 'expense:updated':
        ref.invalidate(managementExpensesProvider);
        ref.invalidate(managerDashboardProvider);
        ref.invalidate(driverDashboardProvider);
        ref.invalidate(settlementsProvider);
        ref.invalidate(roznamchaProvider);
        break;
      case 'booking:updated':
      case 'revenue:updated':
        ref.invalidate(managerDashboardProvider);
        ref.invalidate(managementBookingsProvider);
        ref.invalidate(managementSchedulesProvider);
        ref.invalidate(roznamchaProvider);
        ref.invalidate(standsProvider);
        break;
      case 'staff:registered':
      case 'staff:approved':
      case 'staff:updated':
        ref.invalidate(managementStaffProvider);
        ref.invalidate(managerDashboardProvider);
        ref.invalidate(managementFleetProvider);
        break;
      case 'stand:created':
      case 'stand:updated':
        ref.invalidate(standsProvider);
        ref.invalidate(managementFleetProvider);
        ref.invalidate(managerDashboardProvider);
        break;
      case 'vehicle:registered':
      case 'vehicle:approved':
        ref.invalidate(vehiclesProvider);
        ref.invalidate(managementFleetProvider);
        ref.invalidate(driverVehicleProvider);
        ref.invalidate(managerDashboardProvider);
        ref.invalidate(monshiDashboardProvider);
        break;
      case 'activity:new':
        ref.invalidate(activitiesProvider);
        break;
    }
  });
  ref.onDispose(sub.cancel);
});

class ManagerDashboardData {
  final String addaName;
  final String addaCode;
  final ManagementSummaryModel summary;
  final List<ChartPointModel> dailyRevenue;
  final List<ChartPointModel> weeklyRevenue;
  final List<ChartPointModel> monthlyRevenue;
  final List<ChartPointModel> standRevenue;
  final List<BusScheduleModel> schedules;
  final List<TripExpenseModel> recentExpenses;
  final List<ActivityLogModel> recentActivities;

  const ManagerDashboardData({
    this.addaName = '',
    this.addaCode = '',
    required this.summary,
    this.dailyRevenue = const [],
    this.weeklyRevenue = const [],
    this.monthlyRevenue = const [],
    this.standRevenue = const [],
    required this.schedules,
    required this.recentExpenses,
    this.recentActivities = const [],
  });
}

class ManagerDashboardNotifier extends AsyncNotifier<ManagerDashboardData> {
  @override
  Future<ManagerDashboardData> build() => _fetch();

  Future<ManagerDashboardData> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/dashboard');
    final data = res.data['data'] as Map<String, dynamic>;
    final adda = data['adda'] is Map<String, dynamic> ? data['adda'] as Map<String, dynamic> : null;
    final analytics = data['analytics'] is Map<String, dynamic> ? data['analytics'] as Map<String, dynamic> : {};

    List<ChartPointModel> parseSeries(String key) =>
        (analytics[key] as List<dynamic>? ?? [])
            .map((e) => ChartPointModel.fromJson(e as Map<String, dynamic>))
            .toList();

    return ManagerDashboardData(
      addaName: adda?['name']?.toString() ?? '',
      addaCode: adda?['code']?.toString() ?? '',
      summary: ManagementSummaryModel.fromJson(data['summary'] as Map<String, dynamic>),
      dailyRevenue: parseSeries('dailyRevenue'),
      weeklyRevenue: parseSeries('weeklyRevenue'),
      monthlyRevenue: parseSeries('monthlyRevenue'),
      standRevenue: parseSeries('standRevenue'),
      schedules: (data['schedules'] as List<dynamic>? ?? [])
          .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentExpenses: (data['recentExpenses'] as List<dynamic>? ?? [])
          .map((e) => TripExpenseModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentActivities: (data['recentActivities'] as List<dynamic>? ?? [])
          .map((e) => ActivityLogModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final managerDashboardProvider =
    AsyncNotifierProvider<ManagerDashboardNotifier, ManagerDashboardData>(
  ManagerDashboardNotifier.new,
);

// Bus Stands
class StandsNotifier extends AsyncNotifier<List<StandModel>> {
  @override
  Future<List<StandModel>> build() => _fetch();

  Future<List<StandModel>> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/stands');
    final list = res.data['data']['stands'] as List<dynamic>? ?? [];
    return list.map((e) => StandModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> createStand(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/stands', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(managementFleetProvider);
  }

  Future<void> updateStand(String id, Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.put('/management/stands/$id', data: payload);
    ref.invalidateSelf();
    ref.invalidate(standDetailsProvider(id));
  }

  Future<void> toggleStand(String id) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/stands/$id/toggle');
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
  }
}

final standsProvider = AsyncNotifierProvider<StandsNotifier, List<StandModel>>(StandsNotifier.new);

final standDetailsProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, standId) async {
  final client = ref.read(dioClientProvider);
  final res = await client.dio.get('/management/stands/$standId/details');
  return Map<String, dynamic>.from(res.data['data'] as Map);
});

class ManagementFleetData {
  final List<BusModel> buses;
  final List<BusRouteModel> routes;
  final List<CarModel> cars;
  final List<AppUser> drivers;
  final List<StandModel> stands;

  const ManagementFleetData({
    required this.buses,
    required this.routes,
    required this.cars,
    required this.drivers,
    this.stands = const [],
  });
}

class ManagementFleetNotifier extends AsyncNotifier<ManagementFleetData> {
  @override
  Future<ManagementFleetData> build() => _fetch();

  Future<ManagementFleetData> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/fleet');
    final fleet = res.data['data'] as Map<String, dynamic>;
    return ManagementFleetData(
      buses: (fleet['buses'] as List<dynamic>? ?? [])
          .map((e) => BusModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      routes: (fleet['routes'] as List<dynamic>? ?? [])
          .map((e) => BusRouteModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      cars: (fleet['cars'] as List<dynamic>? ?? [])
          .map((e) => CarModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      drivers: (fleet['drivers'] as List<dynamic>? ?? [])
          .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
          .toList(),
      stands: (fleet['stands'] as List<dynamic>? ?? [])
          .map((e) => StandModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> createBus(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/buses', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(vehiclesProvider);
  }

  Future<void> createRoute(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/routes', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
  }

  Future<void> createCar(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/cars', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
  }
}

final managementFleetProvider =
    AsyncNotifierProvider<ManagementFleetNotifier, ManagementFleetData>(
  ManagementFleetNotifier.new,
);

// Vehicles Directory + Approval
class VehiclesNotifier extends AsyncNotifier<List<BusModel>> {
  @override
  Future<List<BusModel>> build() {
    final filter = ref.watch(vehicleFilterProvider);
    return _fetch(filter);
  }

  Future<List<BusModel>> _fetch(ManagementFilter filter) async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/vehicles', queryParameters: {
      if (filter.search.trim().isNotEmpty) 'search': filter.search.trim(),
      if (filter.statusFilter != 'all') 'category': filter.statusFilter,
    });
    final list = res.data['data']['vehicles'] as List<dynamic>? ?? [];
    return list.map((e) => BusModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final filter = ref.read(vehicleFilterProvider);
    state = await AsyncValue.guard(() => _fetch(filter));
  }

  Future<void> updateApproval(String busId, String approvalStatus, {String rejectionReason = ''}) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/vehicles/$busId/approval', data: {
      'approvalStatus': approvalStatus,
      'rejectionReason': rejectionReason,
    });
    ref.invalidateSelf();
    ref.invalidate(managementFleetProvider);
    ref.invalidate(managerDashboardProvider);
  }
}

final vehiclesProvider = AsyncNotifierProvider<VehiclesNotifier, List<BusModel>>(VehiclesNotifier.new);

class ManagementSchedulesNotifier extends AsyncNotifier<List<BusScheduleModel>> {
  @override
  Future<List<BusScheduleModel>> build() {
    final filter = ref.watch(scheduleFilterProvider);
    return _fetch(filter);
  }

  Future<List<BusScheduleModel>> _fetch(ManagementFilter filter) async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/schedules', queryParameters: {
      if (filter.search.trim().isNotEmpty) 'search': filter.search.trim(),
      if (filter.dateFilter != 'all') 'dateFilter': filter.dateFilter,
      if (filter.statusFilter != 'all') 'status': filter.statusFilter,
    });
    final list = res.data['data']['schedules'] as List<dynamic>? ?? [];
    return list.map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final filter = ref.read(scheduleFilterProvider);
    state = await AsyncValue.guard(() => _fetch(filter));
  }

  Future<void> createSchedule(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/schedules', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(monshiDashboardProvider);
    ref.invalidate(driverTripsProvider);
    ref.invalidate(driverDashboardProvider);
  }

  Future<void> updateStatus(String scheduleId, String status) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/schedules/$scheduleId/status', data: {'status': status});
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(monshiDashboardProvider);
    ref.invalidate(driverTripsProvider);
    ref.invalidate(driverDashboardProvider);
    ref.invalidate(settlementsProvider);
  }

  Future<void> updateQueueAssignment(
    String scheduleId, {
    int? queueNumber,
    String? driverId,
    String? status,
  }) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/schedules/$scheduleId/status', data: {
      'queueNumber': ?queueNumber,
      'driverId': ?driverId,
      'status': ?status,
    });
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(monshiDashboardProvider);
    ref.invalidate(driverTripsProvider);
    ref.invalidate(driverDashboardProvider);
    ref.invalidate(settlementsProvider);
  }
}

final managementSchedulesProvider =
    AsyncNotifierProvider<ManagementSchedulesNotifier, List<BusScheduleModel>>(
  ManagementSchedulesNotifier.new,
);

class ManagementStaffNotifier extends AsyncNotifier<List<AppUser>> {
  @override
  Future<List<AppUser>> build() => _fetch();

  Future<List<AppUser>> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/staff');
    final list = res.data['data']['staff'] as List<dynamic>? ?? [];
    return list.map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> createStaff(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/staff', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(managementFleetProvider);
  }

  Future<void> approveStaff(String userId, String approvalStatus, {String? standId}) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/staff/$userId/approval', data: {
      'approvalStatus': approvalStatus,
      if (standId != null && standId.isNotEmpty) 'standId': standId,
    });
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(managementFleetProvider);
    ref.invalidate(vehiclesProvider);
  }

  Future<void> assignStand(String userId, {String? standId, String? assignedVehicle}) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/staff/$userId/assign', data: {
      'standId': ?standId,
      'assignedVehicle': ?assignedVehicle,
    });
    ref.invalidateSelf();
    ref.invalidate(managementFleetProvider);
  }

  Future<void> toggleActive(String userId) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/staff/$userId/toggle');
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(managementFleetProvider);
  }
}

final managementStaffProvider =
    AsyncNotifierProvider<ManagementStaffNotifier, List<AppUser>>(
  ManagementStaffNotifier.new,
);

class ManagementBookingsData {
  final List<BusBookingModel> busBookings;
  final List<CarBookingModel> carBookings;

  const ManagementBookingsData({
    required this.busBookings,
    required this.carBookings,
  });
}

class ManagementBookingsNotifier extends AsyncNotifier<ManagementBookingsData> {
  @override
  Future<ManagementBookingsData> build() {
    final filter = ref.watch(bookingFilterProvider);
    return _fetch(filter);
  }

  Future<ManagementBookingsData> _fetch(ManagementFilter filter) async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/bookings', queryParameters: {
      if (filter.search.trim().isNotEmpty) 'search': filter.search.trim(),
      if (filter.dateFilter != 'all') 'dateFilter': filter.dateFilter,
      if (filter.statusFilter != 'all') 'paymentStatus': filter.statusFilter,
    });
    final data = res.data['data'] as Map<String, dynamic>;
    return ManagementBookingsData(
      busBookings: (data['busBookings'] as List<dynamic>? ?? [])
          .map((e) => BusBookingModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      carBookings: (data['carBookings'] as List<dynamic>? ?? [])
          .map((e) => CarBookingModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final filter = ref.read(bookingFilterProvider);
    state = await AsyncValue.guard(() => _fetch(filter));
  }

  Future<void> settleBooking(String bookingId, String type) async {
    final client = ref.read(dioClientProvider);
    await client.dio.put('/management/bookings/$bookingId/settle', data: {'type': type});
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(roznamchaProvider);
    ref.invalidate(settlementsProvider);
  }

  Future<void> cancelBooking(String bookingId, String type) async {
    final client = ref.read(dioClientProvider);
    final endpoint = type == 'bus' ? '/bookings/$bookingId/cancel' : '/bookings/car/$bookingId/cancel';
    await client.dio.put(endpoint, data: {'reason': 'Cancelled at counter'});
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(managementSchedulesProvider);
  }
}

final managementBookingsProvider =
    AsyncNotifierProvider<ManagementBookingsNotifier, ManagementBookingsData>(
  ManagementBookingsNotifier.new,
);

class ManagementExpensesNotifier extends AsyncNotifier<List<TripExpenseModel>> {
  @override
  Future<List<TripExpenseModel>> build() {
    final filter = ref.watch(expenseFilterProvider);
    return _fetch(filter);
  }

  Future<List<TripExpenseModel>> _fetch(ManagementFilter filter) async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/expenses', queryParameters: {
      if (filter.search.trim().isNotEmpty) 'search': filter.search.trim(),
      if (filter.dateFilter != 'all') 'dateFilter': filter.dateFilter,
      if (filter.statusFilter != 'all') 'status': filter.statusFilter,
    });
    final list = res.data['data']['expenses'] as List<dynamic>? ?? [];
    return list.map((e) => TripExpenseModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final filter = ref.read(expenseFilterProvider);
    state = await AsyncValue.guard(() => _fetch(filter));
  }

  Future<void> createExpense(Map<String, dynamic> payload, {XFile? receiptFile}) async {
    final client = ref.read(dioClientProvider);
    dynamic dataPayload = payload;
    if (receiptFile != null && !kIsWeb && !client.isDemoOfflineMode) {
      dataPayload = FormData.fromMap({
        ...payload,
        'receipt': await MultipartFile.fromFile(receiptFile.path),
      });
    }
    await client.dio.post('/management/expenses', data: dataPayload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(driverDashboardProvider);
    ref.invalidate(settlementsProvider);
  }

  Future<void> editExpense(String expenseId, Map<String, dynamic> payload, {XFile? receiptFile}) async {
    final client = ref.read(dioClientProvider);
    dynamic dataPayload = payload;
    if (receiptFile != null && !kIsWeb && !client.isDemoOfflineMode) {
      dataPayload = FormData.fromMap({
        ...payload,
        'receipt': await MultipartFile.fromFile(receiptFile.path),
      });
    }
    await client.dio.put('/management/expenses/$expenseId', data: dataPayload);
    ref.invalidateSelf();
    ref.invalidate(driverDashboardProvider);
  }

  Future<void> updateStatus(String expenseId, String status) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/expenses/$expenseId/status', data: {'status': status});
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(roznamchaProvider);
    ref.invalidate(settlementsProvider);
  }
}

final managementExpensesProvider =
    AsyncNotifierProvider<ManagementExpensesNotifier, List<TripExpenseModel>>(
  ManagementExpensesNotifier.new,
);

// Monshi & Driver Operational Dashboards + Driver Vehicle
final monshiDashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final client = ref.read(dioClientProvider);
  final res = await client.dio.get('/management/monshi/dashboard');
  return Map<String, dynamic>.from(res.data['data'] as Map);
});

final driverDashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final client = ref.read(dioClientProvider);
  final res = await client.dio.get('/management/driver/dashboard');
  return Map<String, dynamic>.from(res.data['data'] as Map);
});

class DriverVehicleNotifier extends AsyncNotifier<BusModel?> {
  @override
  Future<BusModel?> build() => _fetch();

  Future<BusModel?> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/driver/vehicle');
    final raw = res.data['data']['vehicle'];
    if (raw is Map<String, dynamic>) return BusModel.fromJson(raw);
    return null;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> updateVehicle(Map<String, dynamic> payload, {XFile? photo}) async {
    final client = ref.read(dioClientProvider);
    dynamic body = payload;
    if (photo != null && !kIsWeb && !client.isDemoOfflineMode) {
      body = FormData.fromMap({
        ...payload,
        'vehiclePhoto': await MultipartFile.fromFile(photo.path),
      });
    }
    await client.dio.put('/management/driver/vehicle', data: body);
    ref.invalidateSelf();
    ref.invalidate(driverDashboardProvider);
  }
}

final driverVehicleProvider = AsyncNotifierProvider<DriverVehicleNotifier, BusModel?>(DriverVehicleNotifier.new);

class DriverTripsNotifier extends AsyncNotifier<List<BusScheduleModel>> {
  @override
  Future<List<BusScheduleModel>> build() => _fetch();

  Future<List<BusScheduleModel>> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/driver/trips');
    final list = res.data['data']['trips'] as List<dynamic>? ?? [];
    return list.map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> updateTripStatus(String scheduleId, String status) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/schedules/$scheduleId/status', data: {'status': status});
    ref.invalidateSelf();
    ref.invalidate(managementSchedulesProvider);
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(driverDashboardProvider);
    ref.invalidate(settlementsProvider);
  }
}

final driverTripsProvider =
    AsyncNotifierProvider<DriverTripsNotifier, List<BusScheduleModel>>(
  DriverTripsNotifier.new,
);

class RoznamchaData {
  final RoznamchaSummaryModel liveSummary;
  final List<DailyClosingModel> closings;

  const RoznamchaData({required this.liveSummary, required this.closings});
}

class RoznamchaNotifier extends AsyncNotifier<RoznamchaData> {
  @override
  Future<RoznamchaData> build() => _fetch();

  Future<RoznamchaData> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/roznamcha');
    final data = res.data['data'] as Map<String, dynamic>;
    return RoznamchaData(
      liveSummary: RoznamchaSummaryModel.fromJson(data['liveSummary'] as Map<String, dynamic>),
      closings: (data['closings'] as List<dynamic>? ?? [])
          .map((e) => DailyClosingModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> submitClosing({required int cashCountedPkr, String notes = ''}) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/roznamcha', data: {
      'cashCountedPkr': cashCountedPkr,
      'notes': notes,
    });
    ref.invalidateSelf();
  }

  Future<void> verifyClosing(String closingId) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/roznamcha/$closingId/verify');
    ref.invalidateSelf();
  }
}

final roznamchaProvider = AsyncNotifierProvider<RoznamchaNotifier, RoznamchaData>(
  RoznamchaNotifier.new,
);

class SettlementsNotifier extends AsyncNotifier<List<TripSettlementModel>> {
  @override
  Future<List<TripSettlementModel>> build() => _fetch();

  Future<List<TripSettlementModel>> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/settlements');
    final list = res.data['data']['settlements'] as List<dynamic>? ?? [];
    return list.map((e) => TripSettlementModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> settleTrip(String scheduleId, {String notes = ''}) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/settlements', data: {
      'scheduleId': scheduleId,
      'notes': notes,
    });
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
  }
}

final settlementsProvider =
    AsyncNotifierProvider<SettlementsNotifier, List<TripSettlementModel>>(
  SettlementsNotifier.new,
);

class ChatContactsNotifier extends AsyncNotifier<List<ChatContactModel>> {
  @override
  Future<List<ChatContactModel>> build() => _fetch();

  Future<List<ChatContactModel>> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/chats/contacts');
    final list = res.data['data']['contacts'] as List<dynamic>? ?? [];
    return list.map((e) => ChatContactModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> sendMessage(String peerId, String text) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/chats/$peerId', data: {'text': text.trim()});
    ref.invalidate(chatMessagesProvider(peerId));
    ref.invalidateSelf();
  }
}

final chatContactsProvider =
    AsyncNotifierProvider<ChatContactsNotifier, List<ChatContactModel>>(
  ChatContactsNotifier.new,
);

final unreadChatCountProvider = Provider<int>((ref) {
  final contacts = ref.watch(chatContactsProvider).valueOrNull ?? const <ChatContactModel>[];
  return contacts.fold<int>(0, (sum, c) => sum + c.unreadCount);
});

final chatMessagesProvider =
    FutureProvider.family<List<ChatMessageModel>, String>((ref, peerId) async {
  final client = ref.read(dioClientProvider);
  final res = await client.dio.get('/management/chats/$peerId');
  final list = res.data['data']['messages'] as List<dynamic>? ?? [];
  return list.map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>)).toList();
});

final activitiesProvider = FutureProvider<List<ActivityLogModel>>((ref) async {
  final client = ref.read(dioClientProvider);
  final res = await client.dio.get('/management/activities');
  final list = res.data['data']['activities'] as List<dynamic>? ?? [];
  return list.map((e) => ActivityLogModel.fromJson(e as Map<String, dynamic>)).toList();
});
