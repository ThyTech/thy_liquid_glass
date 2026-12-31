import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../core/app_space.dart';
import '../core/app_strings.dart';
import '../features/controls/controls_page.dart';
import '../features/explore/explore_page.dart';
import '../features/saved/saved_page.dart';
import '../features/settings/settings_page.dart';

/// The four tabs under a floating, fully glass nav bar: a clear bar the
/// pages scroll behind, with a floating glass lens on the selected tab.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.glass,
    required this.mode,
    required this.onMode,
    required this.locale,
    required this.onLocale,
  });

  final GlassAppearanceController glass;
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onMode;

  /// Null = the device language.
  final Locale? locale;
  final ValueChanged<Locale?> onLocale;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final Set<String> _saved = {};

  void _toggleSaved(String id) =>
      setState(() => _saved.contains(id) ? _saved.remove(id) : _saved.add(id));

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final appearance = GlassAppearanceScope.of(context);
    return Scaffold(
      extendBody: true,
      // Hidden tabs keep their state but stop animating (TickerMode).
      body: IndexedStack(
        index: _tab,
        children: [
          for (final (i, page) in [
            ExplorePage(saved: _saved, onToggleSaved: _toggleSaved),
            SavedPage(
              saved: _saved,
              onToggleSaved: _toggleSaved,
              onBrowse: () => setState(() => _tab = 0),
            ),
            const ControlsPage(),
            SettingsPage(
              glass: widget.glass,
              mode: widget.mode,
              onMode: widget.onMode,
              locale: widget.locale,
              onLocale: widget.onLocale,
            ),
          ].indexed)
            TickerMode(enabled: i == _tab, child: page),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            0,
            AppSpace.page,
            AppSpace.navGap,
          ),
          child: SizedBox(
            height: AppSpace.navBar,
            child: RepaintBoundary(
              child: GlassNavBar(
                floatingLens: true,
                // Fully clear glass: the page shows through, only blurred.
                fill: kGlassFill,
                items: [
                  GlassNavItem(
                    Icons.explore_outlined,
                    Icons.explore,
                    s.tabExplore,
                  ),
                  GlassNavItem(
                    Icons.favorite_border,
                    Icons.favorite,
                    s.tabSaved,
                  ),
                  GlassNavItem(Icons.tune_outlined, Icons.tune, s.tabControls),
                  GlassNavItem(
                    Icons.settings_outlined,
                    Icons.settings,
                    s.tabSettings,
                  ),
                ],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
                blur: appearance.blurOn,
                dark: dark,
                active: GlassColors.primaryFor(dark: dark),
                inactive: GlassColors.textFor(dark: dark),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
