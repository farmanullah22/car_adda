import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';
import '../localization/app_strings.dart';
import '../models/travel_models.dart';
import '../network/demo_preview_data.dart';
import '../network/dio_client.dart';
import '../network/realtime_service.dart';
import '../network/storage_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient(ref.read(storageServiceProvider));
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final StorageService _storage;

  ThemeModeNotifier(this._storage) : super(ThemeMode.light) {
    _load();
  }

  Future<void> _load() async {
    final isDark = await _storage.isDarkMode();
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await _storage.setDarkMode(next == ThemeMode.dark);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.read(storageServiceProvider));
});

class LanguageNotifier extends StateNotifier<String> {
  final StorageService _storage;

  LanguageNotifier(this._storage) : super('ur') {
    _load();
  }

  Future<void> _load() async {
    state = await _storage.getLanguage();
  }

  Future<void> setLanguage(String lang) async {
    final normalized = lang == 'en' ? 'en' : 'ur';
    state = normalized;
    await _storage.setLanguage(normalized);
  }

  Future<void> toggle() async {
    await setLanguage(state == 'ur' ? 'en' : 'ur');
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, String>((ref) {
  return LanguageNotifier(ref.read(storageServiceProvider));
});

final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(languageProvider));
});

class ApiBaseUrlNotifier extends StateNotifier<String> {
  final StorageService _storage;

  ApiBaseUrlNotifier(this._storage) : super(ApiConstants.defaultBaseUrl) {
    _load();
  }

  Future<void> _load() async {
    state = await _storage.getApiBaseUrl();
  }

  Future<void> updateUrl(String url) async {
    await _storage.setApiBaseUrl(url);
    state = url.trim();
  }
}

final apiBaseUrlProvider = StateNotifierProvider<ApiBaseUrlNotifier, String>((ref) {
  return ApiBaseUrlNotifier(ref.read(storageServiceProvider));
});

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final AppUser? user;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final DioClient _client;
  final StorageService _storage;
  final RealtimeService _realtime;

  AuthNotifier(this._client, this._storage, this._realtime) : super(const AuthState());

  Future<void> _hydrateDemo() async {
    final saved = await _storage.getDemoStateJson();
    if (saved != null && saved.isNotEmpty) {
      _client.demoPreview.importStateJson(saved);
    }
  }

  Future<void> checkSession() async {
    await _hydrateDemo();
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    if (DemoPreviewService.isOfflineToken(token)) {
      _client.isDemoOfflineMode = true;
      _client.demoPreview.setRoleFromToken(token);
    }
    try {
      final res = await _client.dio.get('/users/profile');
      final user = AppUser.fromJson(res.data['data']['user'] as Map<String, dynamic>);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      if (!_client.isDemoOfflineMode) {
        final baseUrl = await _storage.getApiBaseUrl();
        _realtime.connect(apiBaseUrl: baseUrl, token: token);
      }
    } catch (_) {
      _client.isDemoOfflineMode = false;
      await _storage.deleteToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    await _hydrateDemo();
    state = state.copyWith(isLoading: true, error: null);
    _client.isDemoOfflineMode = false;
    final offlineToken = DemoPreviewService.tokenForCredentials(identifier, password);

    try {
      // On non-web mobile APK without custom server, use a fast timeout for demo credentials
      // so the client UI demo activates immediately instead of hanging.
      final res = await _client.dio.post(
        '/auth/login',
        data: {
          'identifier': identifier.trim(),
          'password': password,
        },
        options: offlineToken != null
            ? Options(
                sendTimeout: const Duration(milliseconds: 900),
                receiveTimeout: const Duration(milliseconds: 900),
                extra: const {'demoTimeout': true},
              )
            : null,
      );
      final token = res.data['data']['token'] as String;
      final user = AppUser.fromJson(res.data['data']['user'] as Map<String, dynamic>);
      const allowedRoles = ['manager', 'monshi', 'driver', 'admin'];
      if (!allowedRoles.contains(user.role)) {
        state = state.copyWith(
          isLoading: false,
          error: 'یہ ایپ صرف مردان اڈہ کے عملے (منیجر، منشی، ڈرائیور) کے لیے ہے۔',
        );
        return false;
      }
      await _storage.saveToken(token);
      await _storage.saveRememberedIdentifier(rememberMe ? identifier.trim() : null);
      final baseUrl = await _storage.getApiBaseUrl();
      _realtime.connect(apiBaseUrl: baseUrl, token: token);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      final parsed = _client.parseError(e);
      final isServerRejected = parsed.statusCode == 401 || parsed.statusCode == 403;
      if (offlineToken != null && !isServerRejected) {
        _client.isDemoOfflineMode = true;
        _client.demoPreview.setRoleFromToken(offlineToken);
        await _storage.saveToken(offlineToken);
        await _storage.saveRememberedIdentifier(rememberMe ? identifier.trim() : null);
        final res = await _client.dio.get('/users/profile');
        final user = AppUser.fromJson(res.data['data']['user'] as Map<String, dynamic>);
        state = AuthState(status: AuthStatus.authenticated, user: user);
        return true;
      }
      state = state.copyWith(isLoading: false, error: parsed.message);
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String city = 'Peshawar',
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _client.dio.post('/auth/register', data: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'city': city,
      });
      final token = res.data['data']['token'] as String;
      final user = AppUser.fromJson(res.data['data']['user'] as Map<String, dynamic>);
      const allowedRoles = ['manager', 'monshi', 'driver', 'admin'];
      if (!allowedRoles.contains(user.role)) {
        state = state.copyWith(
          isLoading: false,
          error: 'یہ ایپ صرف مردان اڈہ کے عملے (منیجر، منشی، ڈرائیور) کے لیے ہے۔',
        );
        return false;
      }
      await _storage.saveToken(token);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _client.parseError(e).message);
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      final res = await _client.dio.get('/users/profile');
      final user = AppUser.fromJson(res.data['data']['user'] as Map<String, dynamic>);
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (_) {}
  }

  Future<void> logout() async {
    _client.isDemoOfflineMode = false;
    _realtime.disconnect();
    await _storage.deleteToken();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.read(dioClientProvider),
    ref.read(storageServiceProvider),
    ref.read(realtimeServiceProvider),
  );
});
