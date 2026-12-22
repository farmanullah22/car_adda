import 'package:flutter/material.dart';
import '../../features/authentication/forgot_password_screen.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/signup_screen.dart';
import '../../features/bookings/booking_confirmation_screen.dart';
import '../../features/bookings/payment_screen.dart';
import '../../features/buses/bus_booking_summary_screen.dart';
import '../../features/buses/bus_details_screen.dart';
import '../../features/buses/bus_search_results_screen.dart';
import '../../features/buses/passenger_details_screen.dart';
import '../../features/buses/seat_selection_screen.dart';
import '../../features/cars/car_booking_screen.dart';
import '../../features/cars/car_details_screen.dart';
import '../../features/cars/car_search_screen.dart';
import '../../features/home/main_shell_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/secondary_screens.dart';
import '../../features/splash/splash_screen.dart';
import '../models/travel_models.dart';

class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signup = '/signup';
  static const forgotPassword = '/forgot-password';
  static const mainShell = '/main';

  static const busSearch = '/buses/search';
  static const busDetails = '/buses/details';
  static const seatSelection = '/buses/seats';
  static const passengerDetails = '/buses/passengers';
  static const busBookingSummary = '/buses/summary';

  static const carSearch = '/cars/search';
  static const carDetails = '/cars/details';
  static const carBooking = '/cars/booking';

  static const payment = '/payment';
  static const bookingConfirmation = '/booking-confirmation';

  static const notifications = '/notifications';
  static const editProfile = '/profile/edit';
  static const travelHistory = '/profile/history';
  static const paymentMethods = '/profile/payment-methods';
  static const settings = '/settings';
  static const helpSupport = '/help-support';
  static const aboutUs = '/about-us';
  static const terms = '/terms';
  static const privacy = '/privacy';

  static Route<dynamic> onGenerateRoute(RouteSettings routeSettings) {
    Widget page;
    switch (routeSettings.name) {
      case splash:
        page = const SplashScreen();
        break;
      case onboarding:
        page = const OnboardingScreen();
        break;
      case login:
        page = const LoginScreen();
        break;
      case signup:
        page = const SignupScreen();
        break;
      case forgotPassword:
        page = const ForgotPasswordScreen();
        break;
      case mainShell:
        page = const MainShellScreen();
        break;
      case busSearch:
        page = BusSearchResultsScreen(
          initialArgs: (routeSettings.arguments as Map<String, dynamic>?) ?? {},
        );
        break;
      case busDetails:
        page = BusDetailsScreen(
          scheduleOrBusId: routeSettings.arguments?.toString() ?? '',
        );
        break;
      case seatSelection:
        page = SeatSelectionScreen(schedule: routeSettings.arguments as BusScheduleModel);
        break;
      case passengerDetails:
        final args = routeSettings.arguments as Map<String, dynamic>;
        page = PassengerDetailsScreen(
          schedule: args['schedule'] as BusScheduleModel,
          seats: args['seats'] as List<BusSeatModel>,
        );
        break;
      case busBookingSummary:
        final args = routeSettings.arguments as Map<String, dynamic>;
        page = BusBookingSummaryScreen(
          schedule: args['schedule'] as BusScheduleModel,
          seats: args['seats'] as List<BusSeatModel>,
          passengers: args['passengers'] as List<Map<String, dynamic>>,
          contactName: args['contactName'] as String,
          contactPhone: args['contactPhone'] as String,
          contactEmail: args['contactEmail'] as String,
        );
        break;
      case carSearch:
        page = const CarSearchScreen();
        break;
      case carDetails:
        page = CarDetailsScreen(carId: routeSettings.arguments?.toString() ?? '');
        break;
      case carBooking:
        page = CarBookingScreen(car: routeSettings.arguments as CarModel);
        break;
      case payment:
        page = PaymentScreen(args: routeSettings.arguments as Map<String, dynamic>);
        break;
      case bookingConfirmation:
        page = BookingConfirmationScreen(args: routeSettings.arguments as Map<String, dynamic>);
        break;
      case notifications:
        page = const NotificationsScreen();
        break;
      case editProfile:
        page = const EditProfileScreen();
        break;
      case travelHistory:
        page = const TravelHistoryScreen();
        break;
      case paymentMethods:
        page = const PaymentMethodsScreen();
        break;
      case settings:
        page = const SettingsScreen();
        break;
      case helpSupport:
        page = const StaticInfoScreen(
          title: 'مدد اور سپورٹ • Mardan Adda',
          body:
              'مردان اڈہ ٹرانسپورٹ مینجمنٹ ہیلپ ڈیسک\n\nفون: +92-937-111-673\nای میل: support@mardanadda.pk\n\nیہ نظام صرف مردان اڈہ کے منیجر، منشی اور ڈرائیور حضرات کے لیے ہے۔ کسی بھی ٹرپ، باری یا پرچی کی رہنمائی کے لیے اڈہ آفس سے رابطہ کریں۔',
        );
        break;
      case aboutUs:
        page = const StaticInfoScreen(
          title: 'مردان اڈہ • Mardan Adda',
          body:
              'مردان اڈہ ٹرانسپورٹ مینجمنٹ سسٹم بسوں، کوچز اور گاڑیوں کی آمد و رفت، کاؤنٹر ٹکٹنگ، باری لسٹ، ڈرائیور ڈیوٹی اور یومیہ حساب کتاب کے لیے تیار کیا گیا ہے۔',
        );
        break;
      case terms:
        page = const StaticInfoScreen(
          title: 'قواعد و ضوابط • Terms',
          body:
              '1. تمام کاؤنٹر بکنگز اور نقد وصولیاں منشی یا منیجر کے ذریعے تصدیق کی جائیں گی۔\n2. ڈرائیور حضرات روانگی سے پہلے مسافر فہرست اور گاڑی کی حالت چیک کریں۔\n3. سفر کے تمام اخراجات بل یا تفصیل کے ساتھ سسٹم میں درج کرنا لازمی ہے۔',
        );
        break;
      case privacy:
        page = const StaticInfoScreen(
          title: 'رازداری پالیسی • Privacy',
          body:
              'مردان اڈہ کا ڈیٹا صرف داخلی انتظامی امور، ٹرپ ریکارڈ اور حساب کتاب کے لیے محفوظ کیا جاتا ہے۔ عملے کے اکاؤنٹس صرف منیجر کی منظوری سے بنائے جاتے ہیں۔',
        );
        break;
      default:
        page = const SplashScreen();
    }

    return PageRouteBuilder(
      settings: routeSettings,
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final offsetAnim = Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offsetAnim, child: child),
        );
      },
    );
  }
}
