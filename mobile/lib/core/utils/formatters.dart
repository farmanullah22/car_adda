import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _pkrFormat = NumberFormat('#,##0', 'en_US');

  static String pkr(num amount) => 'PKR ${_pkrFormat.format(amount.round())}';

  static String dateShort(DateTime dt) => DateFormat('EEE, dd MMM yyyy').format(dt.toLocal());

  static String dateCompact(DateTime dt) => DateFormat('dd MMM').format(dt.toLocal());

  static String timeOnly(DateTime dt) => DateFormat('hh:mm a').format(dt.toLocal());

  static String time(DateTime dt) => timeOnly(dt);

  static String dateTime(DateTime dt) => DateFormat('dd MMM, hh:mm a').format(dt.toLocal());

  static String isoDate(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  static String durationFromMinutes(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }

  static String assetPathForKey(String? keyOrUrl) {
    switch (keyOrUrl) {
      case 'asset:sleeper_bus':
        return 'assets/images/sleeper_bus.jpg';
      case 'asset:luxury_coach':
        return 'assets/images/luxury_coach.jpg';
      case 'asset:standard_bus':
        return 'assets/images/standard_bus.jpg';
      case 'asset:luxury_suv':
        return 'assets/images/luxury_suv.jpg';
      case 'asset:sedan_car':
        return 'assets/images/sedan_car.jpg';
      case 'asset:economy_car':
        return 'assets/images/economy_car.jpg';
      case 'asset:destination_islamabad':
        return 'assets/images/destination_islamabad.jpg';
      case 'asset:destination_lahore':
        return 'assets/images/destination_lahore.jpg';
      case 'asset:destination_swat':
        return 'assets/images/destination_swat.jpg';
      default:
        return 'assets/images/luxury_coach.jpg';
    }
  }
}
