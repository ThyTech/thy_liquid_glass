## 0.1.2

* README: HD animated previews (WebP) of the sticky header, nav lens and
  controls, plus a "Hold bubble" section showing a held and dragged nav
  lens, segmented thumb, switch and slider.
* No API or behavior changes.

## 0.1.1

* Analyzer clean on Flutter 3.50 (full static analysis points on pub.dev):
  Flutter 3.50 deprecates `package:flutter/material.dart` in favor of the
  `material_ui` package. The package keeps importing
  `package:flutter/material.dart` (with `// ignore: deprecated_member_use`),
  because `material_ui` has its own `ThemeData`, `Theme` and routes: moving
  now would break every app that still uses `package:flutter/material.dart`
  and Flutter below 3.47. The move follows once apps have migrated.
* No API or behavior changes.

## 0.1.0

* First public version, extracted from a production app: glass widgets with
  lens distortion, glass theme for light and dark, Appearance settings sheet
  (Liquid Glass / Standard, Transparency 90–100% with preview, blur) saved
  with SharedPreferences. No Riverpod or screenutil needed.
* Published as `thy_liquid_glass` (import
  `package:thy_liquid_glass/thy_liquid_glass.dart`).
* `GlassSlider`: iOS 26 slider with a floating glass thumb that lifts into a
  clear lens from the first touch (also when held still) until release,
  briefly after a tap; continuous or with `divisions`, tap to jump,
  haptic ticks, arrow keys and screen reader actions, RTL.
* `GlassSwitch`: iOS 26 switch whose glass thumb rests inside the track and
  lifts into a bubble past it only while pressed (and briefly after a tap,
  while it slides over); tap or drag, liquid bounce when it lands, keyboard
  and screen reader support.
* `GlassKnob`: the floating glass pill used by those controls (own blur,
  lens distortion, rim, shadow; lifts while pressed), for custom controls.
  `overContent: true` makes it a pure lens drawn on top of the content it
  marks (no fill, blur or shadow): it magnifies what is under it and bends
  it at the rim.
* The floating nav bar lens and the floating segmented thumb: a glass pill
  under the selected icon and label keeps it readable over bright content,
  and a clear lens on top of it (where the lens shader runs) shows it
  magnified and bent, like iOS 26. Works inside glass sheets too.
* Glass bottom sheets float like iOS 26 sheets
  (`showAppModalBottomSheet(floating: true)`, the default;
  `GlassSheetSurface(floating:)`): 8 dp from the sides and bottom of the
  screen, all corners rounded (38 dp), the glass edge all around and a soft
  shadow; the content keeps clear of the home bar. `floating: false` keeps
  the edge-to-edge sheet.
* `GlassDecor.clearSurface(alpha:)` / `GlassDecor.chip(alpha:)` set the
  fill of clear glass; `GlassMaterial.controlClearFillOf` is the fill for
  clear glass controls (chips, steppers), glass like the theme buttons
  instead of a bare rim.
* The floating nav lens rests inside the bar as a soft highlight like the
  selected item of the macOS Dock (`GlassKnob(soft: true)`): the glass edge
  and shadow of the glass buttons with half of the glossy top, and the
  lens over the label adds no second rim. Held or dragged, it lifts into a bubble
  that sticks out of the bar. `LiquidGlass(edge:)` sets the edge strength
  (default 1, unchanged).
* Pressing or dragging the floating nav lens or floating segmented thumb
  lifts it into a big clear glass bubble (like the slider thumb while
  dragged); after a tap it stays lifted while it moves, then settles.
* Glass theme buttons swell like a bubble while pressed or held: small
  buttons 10%, wide ones at most 16 dp, so they keep clear of the sheet
  edge and their neighbours. The size is read while painting, so buttons
  still work where intrinsic sizes are asked (e.g. `AlertDialog` actions).
  New `GlassPressSwell` gives custom glass controls (chips, a stepper
  pill) the same swell; drive it from their pressed state.
  `GlassTouchSwell` does it for controls without a pressed state (a glass
  text field): swells while touched, settles on release or once the touch
  becomes a scroll.
  The glass button shape clips at the swollen size, so the whole surface
  and its glass edge grow (Flutter clips buttons with a
  `backgroundBuilder` to their shape, which cut the swell off before).
* `GlassGroupTile` with `onTap` swells like a bubble while pressed
  (`GlassPressSwell`) with the glass press glow, instead of a grey ink
  highlight.
* The lens at the bottom edge of `GlassBar` (fixed headers) and
  `GlassSinkHeader` (a sheet's fixed title) is at full strength as soon as
  content scrolls behind it; only the glass fades in. It faded in with the
  glass (220 ms), so text entering the bar first passed unbent. The title
  glass of `GlassSinkHeader` uses the overlay fill (`GlassMaterial.barFill`)
  like sheets and fixed headers.
* Lens edges (all glass: headers, nav bar, sheets, buttons, knobs) refract
  like thick glass: the rim shows what lies just outside the edge (up to
  0.6 × the edge depth), compressed, with a slightly stronger colour
  fringe. Content approaching a header already bends up into its rim before
  it touches it, and nothing under the glass is hidden. The old mapping
  stretched content from ~10 dp inside the glass over the rim, which hid
  anything within that strip (a card slightly under a header looked cut
  straight).
* The lens band along the bottom of fixed headers, a sheet's fixed title
  and the scroll bar inside sheets is as wide as the nav bar's (0.42 × the
  bar's height, 24–48 dp; `GlassBar.lensDepthFor`, `GlassBar(lensDepth:)`)
  instead of a fixed 24 dp, so content entering bends as visibly as behind
  the nav bar.
* `GlassSheetCloseButton`: the close button of floating glass sheets, a
  44 dp glass circle concentric in the sheet's top right corner (16 dp from
  the top and the side), with `titleTopFor` to center a title on it and
  `GlassSheetSurface.dragHandleExtent`. The Appearance sheet has one
  (`GlassAppearanceStrings.close`, "Tutup" / "Close"; optional, defaults to
  "Close" for custom strings).
* `GlassSinkHeader` (overlay header) masks its body only while the content
  fades under the title. It always pushed a mask layer before, so glass in
  the body (segmented thumb, slider thumb, buttons) blurred only the
  body's own pixels and showed as a grey pill in the Appearance sheet
  instead of the glass of the same control on a page.
* The lens layer (`GlassLensDistortion`, also inside `GlassKnob`) is
  clipped to the rounded glass shape instead of a rectangle. Inside a
  glass sheet the backdrop it reads differs from the sheet, so the corners
  around a pill (e.g. the segmented thumb in the Appearance sheet) showed
  as a dark square.
* Glass dialogs (`showAppDialog`) are a pane of glass like the macOS
  menus: only the page right behind the dialog is blurred, the rest of the
  page stays sharp under the barrier, and it has the glass edge instead
  of a full outline.
* Glass over content that moves behind it (fixed headers, a sheet's fixed
  title, the nav bar, floating bars, modal sheets, dialogs) follows the
  Transparency setting instead of Transparency - 5, so the content behind
  keeps showing through, bent by the lens at the edges:
  * blur thins with the setting down to the blur of 98%
    (`GlassAppearance.overlayBlurFloor`, about 0.15, sigma about 4 on a
    sheet; `overlayBlurMaxTransparency`), light enough to see the lens
    distortion at the edges at 100%, so text behind never runs into titles
    and labels;
  * fill is a tint in the theme's color plus the Transparency fill
    (`GlassAppearance.overlayFillFloor`; 100% → 0.20, 95% → 0.25,
    90% → 0.30), so sheets and dialogs read as the theme's glass (white in
    light, dark in dark) instead of the color of the page behind;
  * modal glass (modal sheets with their fixed title and scroll bar,
    dialogs) follows the setting only up to 96% and stays there above it
    (`GlassAppearance.modalMaxTransparency`, `modalFill`, `modalBlurScale`;
    `GlassMaterial.modalFill` / `modalBlurScale`), so forms and text on them
    stay readable over any page while fixed headers and bars stay clearer;
    `GlassBar(blurScale:)` for a bar with its own blur;
  * sheets, dialogs and fixed headers blur without the saturation boost
    (`glassFilterOf(saturate: false)`), which turned them blue over the
    light theme's page.
  `GlassAppearance.stickyOffset` is removed. Solid when blur is off.
* New `GlassInputBorder`: glass theme text fields are a pill of glass with
  the glass edge, like the macOS Spotlight field (rounded corners of at
  most 28 dp when taller than one line); focus brightens the edge, errors
  add the error color on top. Standard keeps outlined fields.
* `GlassLensDistortion` follows the glass's size on screen, so the bend
  stays on the edge of scaled glass (e.g. a button growing while held).
* `GlassLensDistortion(magnify:)`: magnifies what is under the glass from
  its center (default 1, unchanged).
* Smooth glass blur on Impeller: the color boost now runs before the blur.
  Run after it, it worked on the blur's smaller texture and showed as
  blocks behind the nav bar and other glass over bright content.
* `LiquidGlass(saturate: false)`: blur without the color boost (default
  true, unchanged); used by the lens over a label to avoid color bands.
* Controls are always glass: buttons and the thumbs of switches, sliders,
  segmented controls and the nav lens use a fixed control glass
  (`GlassMaterial.controlFillOf`, `controlBlurScale`, the 95% default)
  instead of following the Transparency setting, so they never look like a
  solid white pill and never vanish at 100%. Lifted thumbs are clearer
  (`controlLiftedFill`), never fully clear. Thumbs have a glossy sheen
  (light at the top, clear glass at the bottom).
* `glassLabelHalo`: soft white (light) / black (dark) halo behind nav bar
  and segmented labels and icons, so they stay readable over any color
  behind the clear glass.
* Glass floating over scrolling content uses the overlay blur
  (`GlassMaterial.barBlurScale`) at every Transparency: the `GlassNavBar`
  glass and `GlassFloatingAction`. At 100% the content behind them was not
  blurred and ran into their labels. The bar fill still follows `fill`.
* `GlassColors.lightTextSecondary` is darker (gray 700, `#374151`, was
  `#6B7280`) so secondary text stays readable on clear glass over bright
  content in the light theme.
* `GlassSinkHeader(divider: true)`: a hairline under the fixed title of a
  sheet (`GlassColors.hairlineFor`). The Appearance sheet uses it.
* The Appearance sheet uses the floating glass controls
  (`floatingThumb: true`, `GlassSlider`).
* `GlassSegmentedControl(floatingThumb: true)`: grey inset track with a
  glass pill thumb that rests inside the track like the floating nav lens
  (`GlassKnob(soft: true)`) and lifts into a bubble past the track only
  while pressed or dragged (`GlassKnob.insetLiftScale`, 1.45).
* `GlassNavBar(floatingLens: true)`: the selected tab is a floating glass
  lens bigger than the bar; `fill:` sets the bar glass opacity (e.g.
  `kGlassFill` for a fully clear bar).
* iOS 26 / macOS style glass edge on every glass surface (cards, chips,
  buttons, nav bar and its lens, knobs, sheets, dialogs): not an outline
  but the thin, soft rim of a piece of glass, like the macOS menus. A
  translucent hairline of light (0.5 dp) is brightest along the top, very
  faint on the sides (never a border frame) and a little brighter along
  the bottom; the light theme's dark hairline and the flat glass rims
  (`glassButtonRim`) are 0.5 dp too; inside it a very
  faint bevel (light at the top, shade at the bottom) adds a hint of
  volume. The light is translucent white,
  so it takes the color of whatever is behind the glass; contrast follows
  the light/dark theme (`paintGlassEdge`, `glow:` to override). Bottom
  sheets keep the light on their top edge and corners only
  (`paintGlassEdge(topOnly: true)`): lines down their tall sides read as a
  border frame.
  Replaces the soft white diagonal rim.
* `LiquidGlass(grouped: false)` gives the glass its own backdrop.
  `GlassNavBar` uses it while the lens is on, so the lens distortion stays
  visible while the page scrolls.
* Theme buttons (Elevated, Filled, Outlined) are real glass in the Liquid
  Glass look: own backdrop blur, sheen, bright rim and lens distortion at the
  pill edges (`ButtonStyle.backgroundBuilder`). Standard look unchanged.
* `LiquidGlassTheme.light/dark`: `FilledButton` uses the brand color
  (`GlassColors.primaryFor`) so it stays tinted glass in dark mode too.
* In the Liquid Glass look `TextButton` is a clear glass pill and
  `IconButton` a clear glass circle (Standard look and icon buttons inside
  text fields stay plain).
* MIT license.
