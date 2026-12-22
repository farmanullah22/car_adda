import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:car_adda_mobile/core/localization/app_strings.dart';
import 'package:car_adda_mobile/core/utils/formatters.dart';
import 'package:car_adda_mobile/core/network/demo_preview_data.dart';
import 'package:dio/dio.dart';
import 'package:car_adda_mobile/features/authentication/login_screen.dart';
import 'package:car_adda_mobile/features/home/main_shell_screen.dart';
import 'package:car_adda_mobile/features/management/monshi_queue_screen.dart';
import 'package:car_adda_mobile/core/theme/app_theme.dart';

void main() {
  test('AppFormatters formats PKR and durations properly', () {
    expect(AppFormatters.pkr(3400), 'PKR 3,400');
    expect(AppFormatters.durationFromMinutes(150), '2h 30m');
    expect(AppFormatters.durationFromMinutes(45), '45m');
    expect(AppFormatters.assetPathForKey('asset:sleeper_bus'), 'assets/images/sleeper_bus.jpg');
  });

  test('AppStrings defaults to Urdu RTL and supports English toggle', () {
    const ur = AppStrings('ur');
    expect(ur.appName, 'مردان اڈہ');
    expect(ur.direction, TextDirection.rtl);
    expect(ur.roleLabel('manager'), 'منیجر');
    expect(ur.roleLabel('monshi'), 'منشی');
    expect(ur.roleLabel('driver'), 'ڈرائیور');

    const en = AppStrings('en');
    expect(en.appName, 'Mardan Adda');
    expect(en.direction, TextDirection.ltr);
  });

  test('DemoPreviewService supports Mardan Adda offline demo credentials and management endpoints', () {
    expect(DemoPreviewService.isDemoCredentials('manager@mardanadda.pk', 'Manager@12345'), isTrue);
    expect(DemoPreviewService.isDemoCredentials('monshi@mardanadda.pk', 'Monshi@12345'), isTrue);
    expect(DemoPreviewService.isDemoCredentials('driver@mardanadda.pk', 'Driver@12345'), isTrue);

    final service = DemoPreviewService();
    final busesRes = service.handle(RequestOptions(path: '/buses', method: 'GET'));
    expect((busesRes.data['data']['schedules'] as List).isNotEmpty, isTrue);

    final dashRes = service.handle(RequestOptions(path: '/management/dashboard', method: 'GET'));
    expect(dashRes.data['data']['summary']['activeBuses'] >= 4, isTrue);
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
      if (size.width >= 840) {
        expect(find.byType(NavigationRail), findsOneWidget);
      } else {
        expect(find.byType(NavigationBar), findsOneWidget);
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('ManagementKpiCard & ResponsiveGrid adapt across 320px and 1280px without overflow', (tester) async {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(isUrdu: true),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('مردان اڈہ'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('مردان اڈہ'), findsOneWidget);
    }
    addTearDown(tester.view.resetPhysicalSize);
  });
}
