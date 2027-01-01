import 'package:flutter/material.dart';

class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isUrdu => lang == 'ur';
  TextDirection get direction => isUrdu ? TextDirection.rtl : TextDirection.ltr;

  String t(String ur, String en) => isUrdu ? ur : en;

  // Brand & Core
  String get appName => t('مردان اڈہ', 'Mardan Adda');
  String get appSubtitle => t('ٹرانسپورٹ مینجمنٹ سسٹم', 'Transport Management System');
  String get staffOnlyBadge => t('صرف عملے کے لیے • منیجر، منشی اور ڈرائیور', 'STAFF ONLY • MANAGER, MONSHI & DRIVER');
  String get splashTagline => t('مردان اڈہ انتظامیہ • بس، کوچ اور کار کنٹرول', 'Mardan Adda Management • Coaches & Cars');

  // Roles
  String roleLabel(String role) {
    switch (role) {
      case 'super_admin':
        return t('سپر ایڈمن', 'Super Admin');
      case 'manager':
      case 'admin':
        return t('منیجر', 'Manager');
      case 'monshi':
        return t('منشی', 'Monshi');
      case 'driver':
        return t('ڈرائیور', 'Driver');
      default:
        return t('عملہ', 'Staff');
    }
  }

  // Schedule & Booking Statuses
  String scheduleStatus(String status) {
    switch (status) {
      case 'scheduled':
        return t('شیڈول', 'Scheduled');
      case 'boarding':
        return t('سواری جاری', 'Boarding');
      case 'departed':
        return t('روانہ', 'Departed');
      case 'completed':
        return t('مکمل', 'Completed');
      case 'cancelled':
        return t('منسوخ', 'Cancelled');
      default:
        return status;
    }
  }

  String paymentStatus(String status) {
    switch (status) {
      case 'paid':
        return t('ادا شدہ', 'Paid');
      case 'pending_counter':
        return t('کاؤنٹر پر باقی', 'Pending Counter');
      case 'awaiting_gateway':
        return t('آن لائن باقی', 'Awaiting Payment');
      case 'refunded':
        return t('واپس شدہ', 'Refunded');
      default:
        return t('غیر ادا شدہ', 'Unpaid');
    }
  }

  String expenseStatus(String status) {
    switch (status) {
      case 'approved':
        return t('منظور شدہ', 'Approved');
      case 'rejected':
        return t('مسترد', 'Rejected');
      default:
        return t('زیرِ غور', 'Pending');
    }
  }

  String expenseCategory(String cat) {
    switch (cat) {
      case 'fuel':
        return t('ڈیزل / پٹرول', 'Fuel');
      case 'toll':
        return t('ٹول ٹیکس', 'Toll Tax');
      case 'maintenance':
        return t('مرمت / سروس', 'Maintenance');
      case 'repair':
        return t('ریپئرنگ', 'Repair');
      case 'parking':
        return t('پارکنگ فیس', 'Parking');
      case 'food':
        return t('کھانا / چائے', 'Food');
      default:
        return t('دیگر اخراجات', 'Other');
    }
  }

  String cityName(String city) {
    if (!isUrdu) return city;
    switch (city) {
      case 'Mardan':
        return 'مردان';
      case 'Peshawar':
        return 'پشاور';
      case 'Islamabad':
        return 'اسلام آباد';
      case 'Lahore':
        return 'لاہور';
      case 'Swat':
        return 'سوات';
      case 'Rawalpindi':
        return 'راولپنڈی';
      case 'Abbottabad':
        return 'ایبٹ آباد';
      case 'Multan':
        return 'ملتان';
      case 'Karachi':
        return 'کراچی';
      default:
        return city;
    }
  }

  // Auth / Login
  String get staffPortalTitle => t('انتظامی پورٹل لاگ اِن', 'Management Portal Login');
  String get staffPortalDesc => t(
        'مردان اڈہ کے منیجر، منشی اور ڈرائیور اپنے اکاؤنٹ سے لاگ اِن کریں۔ عوامی رجسٹریشن بند ہے۔',
        'Authorized login for Mardan Adda Manager, Monshi, and Driver staff. Public signup is disabled.',
      );
  String get identifierLabel => t('ای میل یا فون نمبر', 'Email or Phone Number');
  String get identifierHint => t('مثلاً manager@mardanadda.pk', 'e.g. manager@mardanadda.pk');
  String get passwordLabel => t('پاس ورڈ', 'Password');
  String get rememberMe => t('اکاؤنٹ یاد رکھیں', 'Remember me');
  String get forgotPassword => t('پاس ورڈ بھول گئے؟', 'Forgot Password?');
  String get signIn => t('لاگ اِن کریں', 'Sign In');
  String get quickStaffDemo => t('عملے کے ڈیمو اکاؤنٹس (فوری ٹیسٹ)', 'Staff Demo Accounts (Quick Fill)');
  String get staffAccountNote => t(
        'نیا ڈرائیور یا منشی اکاؤنٹ صرف منیجر بنا سکتا ہے۔',
        'New Driver or Monshi accounts can only be created by a Manager.',
      );
  String get invalidIdentifier => t('ای میل یا فون نمبر درج کریں', 'Enter email or phone number');
  String get invalidPassword => t('پاس ورڈ کم از کم 6 حروف کا ہونا چاہیے', 'Password must be at least 6 characters');

  // Navigation Tabs
  String get navDashboard => t('ڈیش بورڈ', 'Dashboard');
  String get navFleet => t('گاڑیاں و روٹس', 'Fleet & Routes');
  String get navStaff => t('عملہ', 'Staff');
  String get navHisab => t('حساب و اخراجات', 'Hisab & Expenses');
  String get navCounter => t('کاؤنٹر بکنگ', 'Counter');
  String get navQueue => t('باری / روانگی', 'Queue');
  String get navBookings => t('پرچیاں / بکنگز', 'Bookings');
  String get navMyTrips => t('میرے ٹرپس', 'My Trips');
  String get navExpenses => t('اخراجات', 'Expenses');
  String get navProfile => t('پروفائل', 'Profile');
  String get navSettings => t('سیٹنگز', 'Settings');

  // Common Actions & Labels
  String get refresh => t('تازہ کریں', 'Refresh');
  String get save => t('محفوظ کریں', 'Save');
  String get cancel => t('منسوخ', 'Cancel');
  String get add => t('شامل کریں', 'Add');
  String get approve => t('منظور کریں', 'Approve');
  String get reject => t('مسترد کریں', 'Reject');
  String get settleCash => t('نقد وصولی تصدیق', 'Settle Cash');
  String get viewManifest => t('مسافر فہرست', 'Passengers');
  String get logout => t('لاگ آؤٹ', 'Log Out');
  String get darkMode => t('ڈارک موڈ', 'Dark Mode');
  String get languageLabel => t('زبان / Language', 'Language / زبان');
  String get urduLabel => t('اردو (RTL)', 'Urdu (RTL)');
  String get englishLabel => t('انگریزی (English)', 'English');
  String get backendUrlLabel => t('بیک اینڈ API لنک', 'Backend REST API URL');
  String get noData => t('کوئی ریکارڈ موجود نہیں', 'No records found');
  String get loading => t('لوڈ ہو رہا ہے...', 'Loading...');
  String get retry => t('دوبارہ کوشش کریں', 'Retry');
  String get seats => t('سیٹیں', 'Seats');
  String get available => t('خالی', 'Available');
  String get booked => t('بک شدہ', 'Booked');
  String get pkr => t('روپے', 'PKR');
  String get queueNo => t('باری نمبر', 'Queue #');

  // Search & Counter Booking
  String get fromCity => t('کہاں سے', 'From');
  String get toCity => t('کہاں تک', 'To');
  String get departure => t('روانگی', 'Departure');
  String get returnLabel => t('واپسی', 'Return');
  String get oneWay => t('یک طرفہ', 'One-Way');
  String get roundTrip => t('دو طرفہ', 'Round-Trip');
  String get busesTab => t('بسیں / کوچ', 'Buses');
  String get carsTab => t('کاریں / وین', 'Cars');
  String get searchBuses => t('بسیں تلاش کریں', 'Search Buses');
  String get findCars => t('دستیاب کاریں دیکھیں', 'Find Available Cars');
  String get selectDepartureCity => t('روانگی کا شہر منتخب کریں', 'Select Departure City');
  String get selectDestinationCity => t('منزل کا شہر منتخب کریں', 'Select Destination City');
  String get passengersLabel => t('مسافر', 'Passengers');
  String get selectSeats => t('سیٹیں منتخب کریں', 'Select Seats');
  String get selected => t('منتخب', 'Selected');
  String get lowerBerth => t('نچلی سیٹ / برتھ', 'Lower Berth');
  String get upperBerth => t('اوپری برتھ', 'Upper Berth');
  String get passengerDetailsTitle => t('مسافر کی تفصیلات', 'Passenger Details');
  String get walkInCustomerNote => t(
        'کاؤنٹر مسافر کا نام اور موبائل نمبر درج کریں',
        'Enter walk-in passenger name and phone number',
      );
  String get contactPhone => t('مسافر کا فون نمبر', 'Passenger Phone');
  String get ticketEmailOptional => t('ای میل (اختیاری)', 'Email (Optional)');
  String get fullName => t('مکمل نام', 'Full Name');
  String get age => t('عمر', 'Age');
  String get gender => t('جنس', 'Gender');
  String get male => t('مرد', 'Male');
  String get female => t('خاتون', 'Female');
  String get otherGender => t('دیگر', 'Other');
  String get reviewSummary => t('بکنگ خلاصہ دیکھیں', 'Review Booking Summary');
  String get bookingSummaryTitle => t('بکنگ کا خلاصہ', 'Booking Summary');
  String get fareBreakdown => t('کرایہ کی تفصیل', 'Fare Breakdown');
  String get seatFare => t('سیٹ کرایہ', 'Seat Fare');
  String get taxLabel => t('ٹیکس (5%)', 'Tax (5%)');
  String get serviceCharge => t('سروس چارجز', 'Service Charge');
  String get totalPayable => t('کل واجب الادا رقم', 'Total Payable');
  String get proceedToPayment => t('ادائیگی کی طرف بڑھیں', 'Proceed to Payment');
  String get paymentMethodTitle => t('ادائیگی کا طریقہ', 'Select Payment Method');
  String get confirmCounterBooking => t('کاؤنٹر پرچی کنفرم کریں', 'Confirm Counter Parchi');
  String get reservationConfirmed => t('بکنگ کنفرم ہو گئی!', 'Reservation Confirmed!');
  String get bookingIdLabel => t('پرچی / بکنگ نمبر', 'Booking ID');
  String get pdfTicket => t('PDF پرچی', 'PDF Parchi');
  String get shareTicket => t('شیئر کریں', 'Share Ticket');
  String get backToHome => t('ڈیش بورڈ پر واپس', 'Back to Dashboard');

  // Filters, Roznamcha & Settlement
  String get searchHint => t('تلاش کریں (نام، نمبر، شہر، کوڈ)...', 'Search (name, plate, city, code)...');
  String get allFilter => t('سب', 'All');
  String get todayFilter => t('آج', 'Today');
  String get weekFilter => t('اس ہفتے', 'This Week');
  String get roznamcha => t('روزنامچہ / ڈیلی کلوزنگ', 'Roznamcha (Daily Closing)');
  String get tripSettlement => t('ڈرائیور ٹرپ حساب', 'Trip Settlement');
  String get submitRoznamcha => t('آج کا روزنامچہ جمع کرائیں', 'Submit Daily Closing');
  String get verifyRoznamcha => t('تصدیق کریں', 'Verify');
  String get settleTrip => t('حساب مکمل کریں', 'Settle Trip');
  String get settled => t('حساب مکمل', 'Settled');

  // Chat & Driver Queue Numbers
  String get navChat => t('چیٹ / رابطہ', 'Staff Chat');
  String get chatSubtitle => t('منشی اور ڈرائیور براہِ راست رابطہ', 'Direct Authorized Staff Messaging');
  String get typeMessageHint => t('پیغام لکھیں...', 'Type a message...');
  String get send => t('بھیجیں', 'Send');
  String get assignQueueTitle => t('نمبر / باری لگائیں', 'Assign Queue Number');
  String get editQueueTitle => t('باری نمبر تبدیل کریں', 'Edit Queue Number');
  String get myQueueNumber => t('میرا باری نمبر', 'My Queue Number');
  String get allAddaQueue => t('اڈہ کی مکمل باری لسٹ', 'Full Adda Queue Board');
  String get offlineShowcaseBadge => t('آف لائن UI ڈیمو فعال ہے', 'Offline UI Showcase Mode');

  // Multi-Adda, Stands, Registration & Vehicle Approvals
  String get navStands => t('اسٹینڈز', 'Bus Stands');
  String get navVehicles => t('گاڑیاں', 'Vehicles');
  String get navRegister => t('عملہ رجسٹریشن', 'Staff Registration');
  String get addaCodeLabel => t('اڈہ کوڈ (مثلاً MRD-001)', 'Adda Code (e.g. MRD-001)');
  String get verifyAddaBtn => t('کوڈ چیک کریں', 'Verify Adda');
  String get selectStandLabel => t('بس اسٹینڈ منتخب کریں', 'Select Bus Stand');
  String get pendingApprovalTitle => t('منظوری کے منتظر', 'Pending Approvals');
  String get approvedLabel => t('منظور شدہ', 'Approved');
  String get pendingLabel => t('زیرِ منظوری', 'Pending');
  String get rejectedLabel => t('مسترد', 'Rejected');
  String get myVehicleTitle => t('میری گاڑی', 'My Vehicle');
  String get uploadPhotoLabel => t('تصویر منتخب کریں', 'Select Photo');
  String get todayLabel => t('آج', 'Today');
  String get monthlyLabel => t('ماہانہ', 'Monthly');
}
