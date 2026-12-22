import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';

class ManagementFilter {
  final String search;
  final String dateFilter; // all | today | week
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

class ManagerDashboardData {
  final ManagementSummaryModel summary;
  final List<BusScheduleModel> schedules;
  final List<TripExpenseModel> recentExpenses;

  const ManagerDashboardData({
    required this.summary,
    required this.schedules,
    required this.recentExpenses,
  });
}

class ManagerDashboardNotifier extends AsyncNotifier<ManagerDashboardData> {
  @override
  Future<ManagerDashboardData> build() => _fetch();

  Future<ManagerDashboardData> _fetch() async {
    final client = ref.read(dioClientProvider);
    final res = await client.dio.get('/management/dashboard');
    final data = res.data['data'] as Map<String, dynamic>;
    return ManagerDashboardData(
      summary: ManagementSummaryModel.fromJson(data['summary'] as Map<String, dynamic>),
      schedules: (data['schedules'] as List<dynamic>? ?? [])
          .map((e) => BusScheduleModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentExpenses: (data['recentExpenses'] as List<dynamic>? ?? [])
          .map((e) => TripExpenseModel.fromJson(e as Map<String, dynamic>))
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

class ManagementFleetData {
  final List<BusModel> buses;
  final List<BusRouteModel> routes;
  final List<CarModel> cars;
  final List<AppUser> drivers;

  const ManagementFleetData({
    required this.buses,
    required this.routes,
    required this.cars,
    required this.drivers,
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
  }
}

final managementFleetProvider =
    AsyncNotifierProvider<ManagementFleetNotifier, ManagementFleetData>(
  ManagementFleetNotifier.new,
);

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
    ref.invalidate(driverTripsProvider);
  }

  Future<void> updateStatus(String scheduleId, String status) async {
    final client = ref.read(dioClientProvider);
    await client.dio.patch('/management/schedules/$scheduleId/status', data: {'status': status});
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(driverTripsProvider);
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

  Future<void> createExpense(Map<String, dynamic> payload) async {
    final client = ref.read(dioClientProvider);
    await client.dio.post('/management/expenses', data: payload);
    ref.invalidateSelf();
    ref.invalidate(managerDashboardProvider);
    ref.invalidate(settlementsProvider);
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
  }
}

final settlementsProvider =
    AsyncNotifierProvider<SettlementsNotifier, List<TripSettlementModel>>(
  SettlementsNotifier.new,
);
