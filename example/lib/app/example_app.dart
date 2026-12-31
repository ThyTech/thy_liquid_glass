import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../core/app_strings.dart';
import 'home_shell.dart';

/// Root widget: [LiquidGlassBuilder] sets the glass material before the
/// themes are built and rebuilds the app when the Appearance changes.
class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key, required this.glass});

  final GlassAppearanceController glass;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  ThemeMode _mode = ThemeMode.system;

  /// Null = the device language (English when it is not supported).
  Locale? _locale;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassBuilder(
      appearance: widget.glass,
      builder: (context, appearance) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppStrings.appName,
        theme: LiquidGlassTheme.light(appearance),
        darkTheme: LiquidGlassTheme.dark(appearance),
        themeMode: _mode,
        // English and Indonesian; the package's Appearance sheet follows
        // the same locale.
        locale: _locale,
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: const [
          AppStrings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: HomeShell(
          glass: widget.glass,
          mode: _mode,
          onMode: (m) => setState(() => _mode = m),
          locale: _locale,
          onLocale: (l) => setState(() => _locale = l),
        ),
      ),
    );
  }
}
