import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import 'app/example_app.dart';

/// Glass Stays: a small travel app built with thy_liquid_glass.
///
/// * Explore: sticky glass header, glass search field and chips, glass
///   icon buttons over pictures, Filters sheet (GlassSlider,
///   GlassSegmentedControl with a floating thumb, GlassSwitch, glass
///   buttons) and a detail page with a floating glass reserve bar.
/// * Controls: every control side by side (iOS 26 controls).
/// * Settings: theme mode and the Appearance sheet (Liquid Glass /
///   Standard, Transparency, blur).
/// * A fully glass nav bar with a floating lens on the selected tab.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Your brand colors; the neutrals follow light/dark automatically.
  GlassColors.configure(
    primary: const Color(0xFF007AFF),
    accent: const Color(0xFF0A84FF),
  );
  // Set from your own performance check (Blur "Auto" turns blur off then).
  GlassDevice.isLowEnd = false;
  final glass = await GlassAppearanceController.load();
  runApp(ExampleApp(glass: glass));
}
