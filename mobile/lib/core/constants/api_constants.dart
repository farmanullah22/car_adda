import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  static String get defaultBaseUrl {
    if (kIsWeb) return 'http://localhost:5000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api';
    }
    return 'http://localhost:5000/api';
  }

  static String hostFromApiBase(String apiBase) {
    if (apiBase.endsWith('/api')) {
      return apiBase.substring(0, apiBase.length - 4);
    }
    return apiBase;
  }

  static const List<String> pakistanCities = [
    'Mardan',
    'Peshawar',
    'Islamabad',
    'Lahore',
    'Swat',
    'Rawalpindi',
    'Abbottabad',
    'Multan',
    'Karachi',
  ];
}
