import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/localization/app_strings.dart';
import 'core/providers/app_providers.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MardanAddaApp()));
}

class MardanAddaApp extends ConsumerWidget {
  const MardanAddaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final lang = ref.watch(languageProvider);
    final strings = AppStrings(lang);

    return MaterialApp(
      title: strings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(isUrdu: strings.isUrdu),
      darkTheme: AppTheme.dark(isUrdu: strings.isUrdu),
      themeMode: themeMode,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      builder: (context, child) {
        return Directionality(
          textDirection: strings.direction,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
