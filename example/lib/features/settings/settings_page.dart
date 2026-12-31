import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import '../../shared/section.dart';

/// Settings tab: theme mode, language, the package's Appearance sheet (Liquid Glass /
/// Standard, Transparency, blur) and a glass dialog.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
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
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final appearance = GlassAppearanceScope.of(context);
    final secondary = GlassColors.textSecondaryFor(dark: dark);
    final valueStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: secondary);

    return GlassStickyHeader(
      header: TabHeader(title: s.tabSettings),
      builder: (context, topInset) => ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpace.page,
          topInset + AppSpace.tight,
          AppSpace.page,
          AppSpace.navClearance,
        ),
        children: [
          SectionCard(
            caption: s.theme,
            padding: const EdgeInsets.all(AppSpace.group),
            child: GlassSegmentedControl<ThemeMode>(
              floatingThumb: true,
              height: 56,
              segments: [
                GlassSegment(
                  value: ThemeMode.system,
                  label: s.system,
                  icon: Icons.brightness_auto_rounded,
                ),
                GlassSegment(
                  value: ThemeMode.light,
                  label: s.light,
                  icon: Icons.light_mode_rounded,
                ),
                GlassSegment(
                  value: ThemeMode.dark,
                  label: s.dark,
                  icon: Icons.dark_mode_rounded,
                ),
              ],
              selected: mode,
              onChanged: onMode,
            ),
          ),
          SectionCard(
            caption: s.language,
            padding: const EdgeInsets.all(AppSpace.group),
            child: GlassSegmentedControl<Locale?>(
              floatingThumb: true,
              segments: [
                GlassSegment(value: null, label: s.system),
                for (final l in AppStrings.supportedLocales)
                  GlassSegment(
                    value: l,
                    label: l.languageCode == 'id'
                        ? AppStrings.indonesian
                        : AppStrings.english,
                  ),
              ],
              selected: locale,
              onChanged: onLocale,
            ),
          ),
          SectionCard(
            caption: s.glass,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: Column(
              children: [
                SectionRow(
                  label: s.appearance,
                  leading: Icon(
                    Icons.auto_awesome_rounded,
                    color: GlassColors.primaryFor(dark: dark),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: secondary),
                  onTap: () =>
                      GlassAppearanceSheet.show(context, controller: glass),
                ),
                const RowDivider(),
                SectionRow(
                  label: s.look,
                  trailing: Text(
                    appearance.isGlass ? s.liquidGlass : s.standard,
                    style: valueStyle,
                  ),
                ),
                const RowDivider(),
                SectionRow(
                  label: s.transparency,
                  trailing: Text(
                    '${appearance.transparency}%',
                    style: valueStyle,
                  ),
                ),
                const RowDivider(),
                SectionRow(
                  label: s.blur,
                  trailing: Text(
                    appearance.blurOn ? s.on : s.off,
                    style: valueStyle,
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            caption: s.dialogs,
            child: OutlinedButton(
              onPressed: () => showAppDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(s.dialogTitle),
                  content: Text(s.dialogBody),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(s.ok),
                    ),
                  ],
                ),
              ),
              child: Text(s.showDialog),
            ),
          ),
        ],
      ),
    );
  }
}
