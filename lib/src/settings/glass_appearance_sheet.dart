// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../appearance/glass_appearance.dart';
import '../appearance/glass_appearance_controller.dart';
import '../theme/glass_colors.dart';
import '../widgets/glass_modal.dart';
import '../widgets/glass_segmented_control.dart';
import '../widgets/glass_sink_header.dart';
import '../widgets/glass_slider.dart';
import '../widgets/liquid_glass.dart';
import 'glass_appearance_strings.dart';

/// Settings > Appearance as a modal bottom sheet: look (Liquid Glass /
/// Standard), glass Transparency (Liquid Glass only, 90–100%, previewed
/// before Apply) and blur. Saved by the [controller] and applied at once.
///
/// The title stays on top under a glass bar with lens distortion; that bar
/// follows the slider value (the preview), not the value in use.
class GlassAppearanceSheet extends StatefulWidget {
  const GlassAppearanceSheet({
    super.key,
    required this.controller,
    this.strings,
  });

  final GlassAppearanceController controller;

  /// Texts; null = [GlassAppearanceStrings.of] (Indonesian or English).
  final GlassAppearanceStrings? strings;

  /// Sheet height relative to the screen. Liquid Glass: always this tall on
  /// every device. Standard: as tall as its content, at most this.
  static const double heightFactor = 0.72;

  static Future<void> show(
    BuildContext context, {
    required GlassAppearanceController controller,
    GlassAppearanceStrings? strings,
  }) => showAppModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // The drag handle is drawn in the header so the title glass covers
    // the sheet from its top edge.
    showDragHandle: false,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * heightFactor,
    ),
    builder: (_) =>
        GlassAppearanceSheet(controller: controller, strings: strings),
  );

  @override
  State<GlassAppearanceSheet> createState() => _GlassAppearanceSheetState();
}

class _GlassAppearanceSheetState extends State<GlassAppearanceSheet> {
  /// Transparency slider value (preview); the title glass follows it.
  /// Null = not moved yet (same as the value in use).
  final _draft = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings ?? GlassAppearanceStrings.of(context);
    final controller = widget.controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hintColor = GlassColors.textSecondaryFor(dark: isDark);

    Widget section(String title, Widget control, List<String> hints) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
            control,
            for (final hint in hints) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  hint,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: hintColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return ValueListenableBuilder<GlassAppearance>(
      valueListenable: controller,
      builder: (context, appearance, _) {
        final sections = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            section(
              s.style,
              GlassSegmentedControl<GlassLook>(
                floatingThumb: true,
                segments: [
                  GlassSegment(value: GlassLook.glass, label: s.glass),
                  GlassSegment(value: GlassLook.standard, label: s.standard),
                ],
                selected: appearance.look,
                onChanged: controller.setLook,
              ),
              [if (GlassDevice.isLowEnd) s.styleLowEndHint],
            ),
            // Liquid Glass only: Standard uses solid surfaces.
            if (appearance.isGlass)
              section(
                s.transparency,
                _TransparencyControl(
                  appearance: appearance,
                  strings: s,
                  onDraft: (v) => _draft.value = v,
                  onApply: controller.setTransparency,
                ),
                [s.transparencyHint, s.transparencyScale],
              ),
            section(
              s.blur,
              GlassSegmentedControl<GlassBlur>(
                floatingThumb: true,
                segments: [
                  GlassSegment(value: GlassBlur.auto, label: s.blurAuto),
                  GlassSegment(value: GlassBlur.on, label: s.blurOn),
                  GlassSegment(value: GlassBlur.off, label: s.blurOff),
                ],
                selected: appearance.blur,
                onChanged: appearance.isGlass ? controller.setBlur : null,
              ),
              [s.blurHint, GlassDevice.isLowEnd ? s.blurAutoOff : s.blurAutoOn],
            ),
          ],
        );

        final titleStyle = Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold);
        // Fixed title; only the sections scroll and sink under the title
        // glass. The listener keeps the sheet's own scrolled-under bar off.
        final Widget content = SafeArea(
          top: false,
          child: NotificationListener<ScrollNotification>(
            onNotification: (_) => true,
            child: GlassSinkHeader(
              overlayHeader: appearance.isGlass && appearance.blurOn,
              dark: isDark,
              expand: appearance.isGlass,
              glassUnderHeader: true,
              divider: true,
              transparency: _draft,
              // Close button concentric in the top right corner, the title
              // centered on it.
              header: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      GlassSheetCloseButton.titleTopFor(context, titleStyle),
                      GlassSheetCloseButton.trailingSpace,
                      16,
                    ),
                    child: Text(s.title, style: titleStyle),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: GlassSheetSurface.dragHandle(dark: isDark),
                  ),
                  Positioned(
                    top: GlassSheetCloseButton.inset,
                    right: GlassSheetCloseButton.inset,
                    child: GlassSheetCloseButton(tooltip: s.close),
                  ),
                ],
              ),
              // Gap under the title divider, as wide as the side padding.
              bodyBuilder: (_, top) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, top + 16, 16, 4),
                child: sections,
              ),
            ),
          ),
        );
        // Liquid Glass: the sheet fills its max height on every device.
        if (!appearance.isGlass) return content;
        return SizedBox(height: double.infinity, child: content);
      },
    );
  }
}

/// Transparency slider with a preview: moving it only changes the preview;
/// the app changes (and saves) when Apply is tapped. Closing the sheet
/// without Apply drops the preview.
class _TransparencyControl extends StatefulWidget {
  const _TransparencyControl({
    required this.appearance,
    required this.strings,
    required this.onApply,
    this.onDraft,
  });

  final GlassAppearance appearance;
  final GlassAppearanceStrings strings;
  final ValueChanged<int> onApply;

  /// Called every time the slider (preview) value changes.
  final ValueChanged<int>? onDraft;

  @override
  State<_TransparencyControl> createState() => _TransparencyControlState();
}

class _TransparencyControlState extends State<_TransparencyControl> {
  late int _draft = widget.appearance.transparency;

  void _setDraft(int v) {
    setState(() => _draft = v);
    widget.onDraft?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final applied = widget.appearance.transparency;
    final changed = _draft != applied;
    final bold = Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GlassPreview(
          preview: widget.appearance.copyWith(transparency: _draft),
          label: '${s.transparencyPreview} $_draft%',
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GlassSlider(
                min: GlassAppearance.minTransparency.toDouble(),
                max: GlassAppearance.maxTransparency.toDouble(),
                divisions:
                    GlassAppearance.maxTransparency -
                    GlassAppearance.minTransparency,
                value: _draft.toDouble(),
                semanticsLabel: s.transparency,
                semanticFormatterCallback: (v) => '${v.round()}%',
                onChanged: (v) => _setDraft(v.round()),
              ),
            ),
            SizedBox(
              width: 48,
              child: Text('$_draft%', textAlign: TextAlign.end, style: bold),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  s.transparencyCurrent(applied),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            if (changed)
              TextButton(
                onPressed: () => _setDraft(applied),
                child: Text(s.cancel),
              ),
            const SizedBox(width: 4),
            FilledButton(
              onPressed: changed ? () => widget.onApply(_draft) : null,
              child: Text(s.apply),
            ),
          ],
        ),
      ],
    );
  }
}

/// Small glass sample over a colorful background, using the fill and blur
/// of the slider value [preview] (not the value in use).
class _GlassPreview extends StatelessWidget {
  const _GlassPreview({required this.preview, required this.label});

  final GlassAppearance preview;
  final String label;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blurOn = GlassAppearanceScope.of(context).blurOn;
    final textColor = GlassColors.textFor(dark: dark);

    Widget dot(double l, double t, double size, Color c) => Positioned(
      left: l,
      top: t,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
    );
    Widget line(double l, double t, double w, Color c) => Positioned(
      left: l,
      top: t,
      child: Container(
        width: w,
        height: 9,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );

    // Gradient + colored shapes so the glass transparency and blur show.
    final background = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2563EB), Color(0xFF14B8A6), Color(0xFFF59E0B)],
        ),
      ),
      child: Stack(
        children: [
          dot(18, 16, 44, const Color(0xFFEF4444)),
          dot(150, 40, 60, const Color(0xFF22C55E)),
          dot(240, 8, 36, Colors.white),
          line(74, 20, 120, Colors.white),
          line(74, 38, 80, Colors.white70),
          line(18, 78, 220, const Color(0xFF0F172A)),
          line(18, 96, 160, const Color(0xFF0F172A)),
          line(18, 114, 200, Colors.white),
        ],
      ),
    );

    final base = dark ? GlassColors.darkBackground : Colors.white;
    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        color: base.withValues(alpha: blurOn ? preview.glassFill : 1),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(
          color: Colors.white.withValues(alpha: dark ? 0.30 : 0.80),
        ),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 18, color: textColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
    if (blurOn) {
      panel = BackdropFilter(
        filter: glassFilter(28, scale: preview.glassBlurScale),
        child: panel,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 140,
        child: Stack(
          children: [
            Positioned.fill(child: background),
            Positioned(
              left: 12,
              right: 12,
              bottom: 0,
              height: 64,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: panel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
