import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:car_adda_mobile/core/utils/formatters.dart';
import 'package:car_adda_mobile/core/network/demo_preview_data.dart';
import 'package:dio/dio.dart';
import 'package:car_adda_mobile/features/onboarding/onboarding_screen.dart';
import 'package:car_adda_mobile/features/authentication/login_screen.dart';
import 'package:car_adda_mobile/features/authentication/signup_screen.dart';
import 'package:car_adda_mobile/features/home/home_screen.dart';
import 'package:car_adda_mobile/features/home/main_shell_screen.dart';
import 'package:car_adda_mobile/core/theme/app_theme.dart';

void main() {
  test('AppFormatters formats PKR and durations properly', () {
    expect(AppFormatters.pkr(3400), 'PKR 3,400');
    expect(AppFormatters.durationFromMinutes(150), '2h 30m');
    expect(AppFormatters.durationFromMinutes(45), '45m');
    expect(AppFormatters.assetPathForKey('asset:sleeper_bus'), 'assets/images/sleeper_bus.jpg');
  });

  test('DemoPreviewService supports demo credentials and bus/car preview endpoints', () {
    expect(DemoPreviewService.isDemoCredentials('demo@caradda.pk', 'Demo@12345'), isTrue);
    expect(DemoPreviewService.isDemoCredentials('user@test.pk', '123456'), isFalse);

    final service = DemoPreviewService();
    final busesRes = service.handle(RequestOptions(path: '/buses', method: 'GET'));
    expect((busesRes.data['data']['schedules'] as List).isNotEmpty, isTrue);

    final carsRes = service.handle(RequestOptions(path: '/cars', method: 'GET'));
    expect((carsRes.data['data']['cars'] as List).isNotEmpty, isTrue);
  });

  testWidgets('OnboardingScreen renders 3 slides and transitions on Continue', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const OnboardingScreen(),
        ),
      ),
    );

    expect(find.text('Book Your Journey'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Travel in Comfort'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Book Your Ride'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });

  testWidgets('LoginScreen shows validation errors and has no overflow on 320px and 1280px', (tester) async {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pump();

      final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
      await tester.ensureVisible(signInBtn);
      await tester.pumpAndSettle();
      await tester.tap(signInBtn);
      await tester.pump();

      expect(find.text('Enter email or phone number'), findsOneWidget);
      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('SignupScreen renders cleanly without overflow on 320px and 1280px', (tester) async {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SignupScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create Account'), findsWidgets);
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('HomeScreen and MainShellScreen render cleanly without overflow on narrow & wide viewports', (tester) async {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(HomeScreen), findsOneWidget);
      if (size.width >= 840) {
        expect(find.byType(NavigationRail), findsOneWidget);
      } else {
        expect(find.byType(NavigationBar), findsOneWidget);
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
  });
}
