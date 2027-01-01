import 'package:car_adda_mobile/core/constants/app_colors.dart';
import 'package:car_adda_mobile/core/localization/app_strings.dart';
import 'package:car_adda_mobile/core/network/demo_preview_data.dart';
import 'package:car_adda_mobile/core/theme/app_theme.dart';
import 'package:car_adda_mobile/core/utils/formatters.dart';
import 'package:car_adda_mobile/features/authentication/login_screen.dart';
import 'package:car_adda_mobile/features/authentication/signup_screen.dart';
import 'package:car_adda_mobile/features/home/main_shell_screen.dart';
import 'package:car_adda_mobile/features/management/driver_expenses_screen.dart';
import 'package:car_adda_mobile/features/management/driver_vehicle_screen.dart';
import 'package:car_adda_mobile/features/management/monshi_queue_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('AppFormatters formats PKR, durations, and PKT timestamps properly', () {
    expect(AppFormatters.pkr(3400), 'PKR 3,400');
    expect(AppFormatters.durationFromMinutes(150), '2h 30m');
    expect(AppFormatters.durationFromMinutes(45), '45m');
    expect(AppFormatters.assetPathForKey('asset:sleeper_bus'), 'assets/images/sleeper_bus.jpg');

    final utc = DateTime.utc(2026, 6, 1, 10, 15);
    final pkt = AppFormatters.toPkt(utc);
    expect(pkt.hour, 15);
    expect(pkt.minute, 15);
  });

  test('AppColors matches Mardan Adda Emerald SaaS palette', () {
    expect(AppColors.emeraldPrimary, const Color(0xFF176B45));
    expect(AppColors.forestSecondary, const Color(0xFF104B35));
    expect(AppColors.goldAccent, const Color(0xFFD6A84F));
    expect(AppColors.lightBackground, const Color(0xFFF7F9F8));
  });

  testWidgets('AppTheme uses Deep Emerald Green SaaS palette in both Light and Dark modes', (tester) async {
    final light = AppTheme.light(isUrdu: true);
    final dark = AppTheme.dark(isUrdu: true);
    await tester.pumpWidget(MaterialApp(theme: light, darkTheme: dark, home: const SizedBox()));
    expect(light.colorScheme.primary, AppColors.emeraldPrimary);
    expect(light.colorScheme.secondary, AppColors.forestSecondary);
    expect(dark.colorScheme.primary, AppColors.emeraldPrimary);
    expect(dark.brightness, Brightness.dark);
  });

  test('AppStrings defaults to Urdu RTL and supports English toggle across all roles', () {
    const ur = AppStrings('ur');
    expect(ur.appName, 'مردان اڈہ');
    expect(ur.direction, TextDirection.rtl);
    expect(ur.roleLabel('super_admin'), 'سپر ایڈمن');
    expect(ur.roleLabel('manager'), 'منیجر');
    expect(ur.roleLabel('monshi'), 'منشی');
    expect(ur.roleLabel('driver'), 'ڈرائیور');

    const en = AppStrings('en');
    expect(en.appName, 'Mardan Adda');
    expect(en.direction, TextDirection.ltr);
    expect(en.roleLabel('super_admin'), 'Super Admin');
  });

  test('DemoPreviewService supports multi-Adda isolation, unique queue # check, expense validation, and JSON persistence', () {
    expect(DemoPreviewService.isDemoCredentials('manager@mardanadda.pk', 'Manager@12345'), isTrue);
    expect(DemoPreviewService.isDemoCredentials('monshi@mardanadda.pk', 'Monshi@12345'), isTrue);
    expect(DemoPreviewService.isDemoCredentials('driver@mardanadda.pk', 'Driver@12345'), isTrue);

    final service = DemoPreviewService();
    service.setSessionForRole('manager');

    // Offline dummy login, token restore, /users/profile & OTP demo flow
    final tok = DemoPreviewService.tokenForCredentials('driver@mardanadda.pk', 'Driver@12345');
    expect(tok, isNotNull);
    expect(DemoPreviewService.isOfflineToken(tok!), isTrue);
    service.setRoleFromToken(tok);
    final profRes = service.handle(RequestOptions(path: '/users/profile', method: 'GET'));
    expect(profRes.data['data']['user']['role'], 'driver');
    final otpRes = service.handle(RequestOptions(path: '/auth/forgot-password', method: 'POST', data: {'identifier': 'driver@mardanadda.pk'}));
    expect(otpRes.data['data']['devOtpPreview'], '123456');
    service.setSessionForRole('manager');

    // Stands lookup for registration
    expect(service.standsForAddaCode('MRD-001').length, greaterThanOrEqualTo(2));
    expect(service.standsForAddaCode('PSH-002').length, greaterThanOrEqualTo(1));

    // Create a stand & verify persistence across export/import
    final standRes = service.handle(RequestOptions(
      path: '/management/stands',
      method: 'POST',
      data: {'name': 'Takht Bhai Stand', 'code': 'MRD-STN-TB'},
    ));
    expect(standRes.statusCode, 201);

    final exported = service.exportStateJson();
    final restored = DemoPreviewService();
    restored.importStateJson(exported);
    restored.setSessionForRole('manager');
    final standsList = restored.handle(RequestOptions(path: '/management/stands', method: 'GET'));
    final names = (standsList.data['data']['stands'] as List).map((e) => e['name']).toList();
    expect(names, contains('Takht Bhai Stand'));

    // Multi-Adda Isolation: Peshawar manager cannot see Mardan Takht Bhai stand
    restored.setSessionForRole('manager_psh');
    final pshStands = restored.handle(RequestOptions(path: '/management/stands', method: 'GET'));
    final pshNames = (pshStands.data['data']['stands'] as List).map((e) => e['name']).toList();
    expect(pshNames, isNot(contains('Takht Bhai Stand')));

    // Monshi queue collision check (#1 is already active on stand-mrd-main)
    restored.setSessionForRole('monshi');
    expect(
      () => restored.handle(RequestOptions(
        path: '/management/schedules',
        method: 'POST',
        data: {'busId': 'bus-1', 'routeId': 'route-mrd-isb', 'queueNumber': 1},
      )),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'statusCode', 409)),
    );

    // Driver expense validation & RBAC chat
    restored.setSessionForRole('driver');
    expect(
      () => restored.handle(RequestOptions(
        path: '/management/expenses',
        method: 'POST',
        data: {'category': 'repair', 'amountPkr': 0},
      )),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'statusCode', 400)),
    );
    final expCreated = restored.handle(RequestOptions(
      path: '/management/expenses',
      method: 'POST',
      data: {'category': 'parking', 'amountPkr': 250, 'description': 'Bay gate parking'},
    ));
    expect(expCreated.statusCode, 201);

    final driverDash = restored.handle(RequestOptions(path: '/management/driver/dashboard', method: 'GET'));
    expect(driverDash.data['data']['vehicle']['registrationNumber'], 'MNA-4420');
  });

  testWidgets('LoginScreen renders Mardan Adda Urdu staff login without overflow on 320px and 1280px', (tester) async {
    for (final size in [const Size(320, 720), const Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(isUrdu: true),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: LoginScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      const ur = AppStrings('ur');
      expect(find.text(ur.staffPortalTitle), findsOneWidget);
      final signInBtn = find.widgetWithText(ElevatedButton, ur.signIn);
      await tester.ensureVisible(signInBtn);
      await tester.pumpAndSettle();
      await tester.tap(signInBtn);
      await tester.pump();

      expect(find.text(ur.invalidIdentifier), findsOneWidget);
      expect(find.text(ur.invalidPassword), findsOneWidget);
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('SignupScreen renders Multi-Adda role & stand registration cleanly without overflow', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(isUrdu: true),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: SignupScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    const ur = AppStrings('ur');
    expect(find.byType(SignupScreen), findsOneWidget);
    expect(find.text(ur.verifyAddaBtn), findsOneWidget);
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('MainShellScreen renders cleanly without overflow on narrow & wide viewports', (tester) async {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(isUrdu: true),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: MainShellScreen(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(MonshiQueueScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('DriverVehicleScreen & DriverExpensesScreen mount cleanly without runtime errors', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(isUrdu: false),
          home: const DriverVehicleScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(DriverVehicleScreen), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(isUrdu: false),
          home: const DriverExpensesScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(DriverExpensesScreen), findsOneWidget);
  });
}
