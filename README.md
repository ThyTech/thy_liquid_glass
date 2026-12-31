# thy_liquid_glass

iOS 26 style Liquid Glass for Flutter, extracted from a production app. One
style for light and dark: only contrast changes. Every widget also has a
**Standard** look (same shapes, solid material) for low-end devices or users
who turn glass off.

- **Glass theme**: `LiquidGlassTheme.light/dark/apply` turns cards, sheets,
  dialogs, menus, inputs and buttons into glass.
- **Glass buttons** through the theme: Elevated/Filled buttons in a clear
  accent color are tinted glass (glassProminent), Outlined and Text buttons
  are clear glass pills, Icon buttons clear glass circles. All blur what is
  behind them, bend it at the edges and glow where the finger touches.
- **Controls** with a floating glass thumb (`GlassKnob`) that lifts into a
  clear lens while dragged:
  - `GlassSlider`: continuous or stepped, tap to jump, haptics, keyboard and
    screen reader support.
  - `GlassSwitch`: tap or drag, liquid bounce when it lands.
  - `GlassSegmentedControl`: tap or drag the lens; `floatingThumb: true` for
    the iOS 26 floating glass pill.
- **Navigation bar** `GlassNavBar` with a liquid lens you can drag between
  tabs; `floatingLens: true` for a floating glass lens bigger than the bar,
  `fill:` for a fully clear bar. The floating lens (and the floating
  segmented thumb) sits on top of the selected icon and label, which show
  magnified and bent through it.
- **Surfaces**: `LiquidGlass`, `GlassDecoration`, `ClearGlass`,
  `GlassDecor`, list cards (`GlassGroupTile`, `GlassStatusRow`, skeleton).
- **Lens distortion** at glass edges (fragment shader, Impeller only; plain
  glass elsewhere): `GlassLensDistortion`, `GlassLensFrame`.
- **Press feel**: `GlassPressSwell` swells a custom glass control while
  held, like the theme buttons; `GlassTouchSwell` does the same for a
  control without a pressed state (e.g. a glass `TextField`);
  `GlassPressGlow.splashFactory` gives an `InkWell` the glass press glow.
- **Sheets and dialogs**: `showAppModalBottomSheet`, `showAppDialog`,
  `GlassSheetSurface`. Glass sheets float like iOS 26 sheets (8 dp from
  the sides and bottom, all corners rounded); `floating: false` keeps the
  edge-to-edge sheet. `GlassSheetCloseButton` is the close button that sits
  concentric in a floating sheet's top right corner.
- **Sticky and sinking headers**: `GlassStickyHeader`, `GlassBar`,
  `GlassSinkHeader`.
- **Progress**: `GlassProgressBar` (determinate and indeterminate).
- **Appearance settings**: Liquid Glass / Standard, glass Transparency
  90–100% with preview + Apply, blur Auto/On/Off, saved with
  SharedPreferences (`GlassAppearanceController`, `GlassAppearanceSheet`,
  English + Indonesian texts).

## Install

The package is private: it is not on pub.dev. Add it from the ThyTech
GitHub repository (your GitHub account needs access to it):

```sh
flutter pub add 'thy_liquid_glass:{"git":{"url":"https://github.com/ThyTech/thy_liquid_glass.git","ref":"main"}}'
```

or in `pubspec.yaml`:

```yaml
dependencies:
  thy_liquid_glass:
    git:
      url: https://github.com/ThyTech/thy_liquid_glass.git
      ref: main          # or a tag / commit to pin a version
```

`flutter pub upgrade thy_liquid_glass` fetches the latest commit of `ref`.
On CI, give the build access to the repository (e.g. a deploy key or a
token in the git URL). The lens shader is declared by the package; the app
needs nothing else.

## Setup

```dart
import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GlassColors.configure(               // your brand; neutrals follow the theme
    primary: const Color(0xFF007AFF),
    accent: const Color(0xFF0A84FF),   // used in the dark theme
  );
  GlassDevice.isLowEnd = false;        // set from your own performance check
  final glass = await GlassAppearanceController.load();
  runApp(MyApp(glass: glass));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.glass});
  final GlassAppearanceController glass;

  @override
  Widget build(BuildContext context) => LiquidGlassBuilder(
        appearance: glass,
        builder: (context, appearance) => MaterialApp(
          theme: LiquidGlassTheme.light(appearance),
          darkTheme: LiquidGlassTheme.dark(appearance),
          home: const HomePage(),
        ),
      );
}
```

`LiquidGlassBuilder` sets the glass material before the theme is built,
repaints once when the appearance changes, and provides
`GlassAppearanceScope` and a shared `BackdropGroup` to every route.

Already have a theme? Use `LiquidGlassTheme.apply(myTheme, appearance: a)`.

## Controls

```dart
GlassSlider(
  value: price,
  min: 100,
  max: 1000,
  divisions: 18,                       // null = continuous
  onChanged: (v) => setState(() => price = v),
);

GlassSwitch(
  value: instantBook,
  onChanged: (v) => setState(() => instantBook = v),
);

GlassSegmentedControl<String>(
  floatingThumb: true,                 // floating glass pill (iOS 26)
  segments: const [
    GlassSegment(value: 'day', label: 'Day'),
    GlassSegment(value: 'week', label: 'Week'),
    GlassSegment(value: 'month', label: 'Month'),
  ],
  selected: range,
  onChanged: (v) => setState(() => range = v),
);
```

Buttons need no extra widget: write `FilledButton`, `OutlinedButton`,
`TextButton` and `IconButton` as usual and the theme makes them glass. For a
one-off style use `glassButton(context, ElevatedButton.styleFrom(...))`.

## Navigation bar

```dart
final dark = Theme.of(context).brightness == Brightness.dark;

Scaffold(
  extendBody: true,                    // pages scroll behind the bar
  body: pages[tab],
  bottomNavigationBar: SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: SizedBox(
        height: 64,
        child: GlassNavBar(
          floatingLens: true,          // floating glass lens on the tab
          fill: kGlassFill,            // fully clear bar
          items: const [
            GlassNavItem(Icons.explore_outlined, Icons.explore, 'Explore'),
            GlassNavItem(Icons.settings_outlined, Icons.settings, 'Settings'),
          ],
          index: tab,
          onChanged: (i) => setState(() => tab = i),
          blur: GlassAppearanceScope.of(context).blurOn,
          dark: dark,
          active: GlassColors.primaryFor(dark: dark),
          inactive: GlassColors.textFor(dark: dark),
        ),
      ),
    ),
  ),
);
```

## Sheets and dialogs

```dart
showAppModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: false,               // the header draws the handle
  builder: (context) => const MySheet(),
);

// In MySheet: the header starts at the sheet's top edge. The close button
// sits concentric in the top right corner; the title is centered on it.
final titleStyle = Theme.of(context).textTheme.titleLarge;
Stack(
  children: [
    Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        GlassSheetCloseButton.titleTopFor(context, titleStyle),
        GlassSheetCloseButton.trailingSpace,
        16,
      ),
      child: Text('Filters', style: titleStyle),
    ),
    Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: GlassSheetSurface.dragHandle(dark: dark),
    ),
    Positioned(
      top: GlassSheetCloseButton.inset,
      right: GlassSheetCloseButton.inset,
      child: const GlassSheetCloseButton(tooltip: 'Close'),
    ),
  ],
);

showAppDialog<void>(context: context, builder: (context) => AlertDialog(...));
```

Use `showAppModalBottomSheet` / `showAppDialog` instead of
`showModalBottomSheet` / `showDialog`: the sheet floats as glass and the
dialog blurs only the page right behind it.

## Settings sheet

```dart
GlassAppearanceSheet.show(context, controller: glass);
```

Texts follow the app locale (`id` → Indonesian, otherwise English). For
other languages pass `strings: GlassAppearanceStrings(...)`.

## Reading the appearance

```dart
final a = GlassAppearanceScope.of(context);
a.isGlass;        // Liquid Glass or Standard
a.blurOn;         // use real blur here?
a.transparency;   // 90–100
```

## Glass over scrolling content

Floating or sticky glass (nav bar, headers, sheets, dialogs) follows the
chosen Transparency like glass cards, so the content behind keeps showing
through, bent by the lens at the edges. Its blur thins with the setting down
to the blur of 98% (`GlassAppearance.overlayBlurFloor`) so text behind never
runs into its own text. Its fill is a light tint in the theme's color plus
the Transparency fill (`GlassAppearance.overlayFillFloor`), so it reads as
the theme's glass instead of the color behind. Modal sheets and dialogs follow
the setting only up to 96% (`GlassAppearance.modalMaxTransparency`) and stay
there above it, so text on them stays readable over any page. It becomes near-opaque when
blur is off, so text stays readable on low-end devices.

## Platforms

Works on every Flutter platform. The lens distortion needs Impeller (iOS,
Android with Impeller); elsewhere the glass is drawn without it.

## Example

`example/` is a small travel app ("Glass Stays"): sticky glass header and
search, glass chips and icon buttons over pictures, a Filters sheet with
`GlassSlider`, a floating `GlassSegmentedControl`, `GlassSwitch` and glass
buttons, a detail page with a floating glass reserve bar, a Controls tab
with every control side by side and a Settings tab with the Appearance
sheet and a language choice (English / Indonesian, or the device
language), all under a fully glass nav bar.

```sh
cd example && flutter run
```

## License

Copyright (c) 2026 ThyTech. All rights reserved. Using, copying or
distributing this package needs written permission from ThyTech; see
[LICENSE](LICENSE).
