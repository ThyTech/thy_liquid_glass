import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import 'stay.dart';
import 'stay_widgets.dart';

/// Filters sheet (glass modal sheet): price slider, place type segmented
/// control, guests stepper, amenity chips and an Instant Book switch.
/// Pops with the chosen [StayFilter].
class FiltersSheet extends StatefulWidget {
  const FiltersSheet({super.key, required this.initial});

  final StayFilter initial;

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  late StayFilter _f = widget.initial;

  static const _maxGuests = 8;
  static const _amenities = [
    Amenity.pool,
    Amenity.spa,
    Amenity.chef,
    Amenity.views,
  ];

  int get _count => sampleStays.where(_f.matches).length;

  /// Close button: a 44 dp glass circle whose center lies on the center of
  /// the floating sheet's corner arc (radius 38), so it sits concentric in
  /// the top right corner, 16 dp from the top and the side.
  static const double _closeSize = 44;
  static final double _closeInset =
      GlassSheetSurface.floatingRadius.topRight.x - _closeSize / 2;

  /// Height of the drag handle row drawn at the top of the header.
  static const double _handleRow = 23;

  void _update(StayFilter f) => setState(() => _f = f);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final ink = GlassColors.textFor(dark: dark);
    final secondary = GlassColors.textSecondaryFor(dark: dark);
    final label = text.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: ink,
    );
    final count = _count;
    final titleStyle = text.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: ink,
    );
    // Title line centered on the close button, never under the handle.
    final titleLine =
        MediaQuery.textScalerOf(context).scale(titleStyle?.fontSize ?? 24) *
        (titleStyle?.height ?? 1.2);
    final titleTop = math.max(
      _handleRow,
      _closeInset + _closeSize / 2 - titleLine / 2,
    );

    Widget group(String title, Widget child, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: label)),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpace.group),
          child,
        ],
      ),
    );

    // Same sheet layout as the Appearance sheet: fixed title, a hairline
    // under it, the filters scroll below.
    return SafeArea(
      top: false,
      child: GlassSinkHeader(
        overlayHeader: false,
        dark: dark,
        expand: false,
        divider: true,
        // The drag handle is drawn here (the sheet is opened without its
        // own) so the close button can sit in the sheet's top right corner,
        // concentric with the corner: as far from the top as from the side.
        header: Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.page + 4,
                titleTop,
                _closeInset + _closeSize + AppSpace.tight,
                AppSpace.group,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.filters, style: titleStyle),
                  Text(
                    s.staysAvailable(count),
                    style: text.bodyMedium?.copyWith(color: secondary),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: GlassSheetSurface.dragHandle(dark: dark),
            ),
            Positioned(
              top: _closeInset,
              right: _closeInset,
              child: IconButton(
                tooltip: s.close,
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(_closeSize),
                  minimumSize: const Size.square(_closeSize),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.close_rounded, size: 22),
              ),
            ),
          ],
        ),
        bodyBuilder: (_, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page + 4,
            AppSpace.page,
            AppSpace.page + 4,
            AppSpace.page,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              group(
                s.maxPrice,
                trailing: Text(
                  _f.maxPrice == null ? s.any : formatPrice(_f.maxPrice!),
                  style: text.bodyMedium?.copyWith(color: secondary),
                ),
                GlassSlider(
                  min: StayPrices.min.toDouble(),
                  max: StayPrices.max.toDouble(),
                  divisions:
                      (StayPrices.max - StayPrices.min) ~/ StayPrices.step,
                  value: (_f.maxPrice ?? StayPrices.max).toDouble(),
                  semanticsLabel: s.maxPrice,
                  semanticFormatterCallback: (v) =>
                      v >= StayPrices.max ? s.any : formatPrice(v.round()),
                  onChanged: (v) => _update(
                    _f.copyWith(
                      maxPrice: () => v >= StayPrices.max ? null : v.round(),
                    ),
                  ),
                ),
              ),
              group(
                s.placeType,
                GlassSegmentedControl<PlaceType?>(
                  floatingThumb: true,
                  segments: [
                    GlassSegment(value: null, label: s.any),
                    for (final t in PlaceType.values)
                      GlassSegment(value: t, label: t.labelOf(s)),
                  ],
                  selected: _f.type,
                  onChanged: (t) => _update(_f.copyWith(type: () => t)),
                ),
              ),
              group(
                s.guests,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.guestCount(_f.guests),
                        style: text.bodyLarge?.copyWith(color: ink),
                      ),
                    ),
                    _Stepper(
                      onMinus: _f.guests > 1
                          ? () => _update(_f.copyWith(guests: _f.guests - 1))
                          : null,
                      onPlus: _f.guests < _maxGuests
                          ? () => _update(_f.copyWith(guests: _f.guests + 1))
                          : null,
                    ),
                  ],
                ),
              ),
              group(
                s.amenities,
                Wrap(
                  spacing: AppSpace.tight,
                  runSpacing: AppSpace.tight,
                  children: [
                    for (final a in _amenities)
                      GlassChip(
                        label: a.labelOf(s),
                        icon: a.icon,
                        selected: _f.amenities.contains(a),
                        onTap: () {
                          final next = {..._f.amenities};
                          next.contains(a) ? next.remove(a) : next.add(a);
                          _update(_f.copyWith(amenities: next));
                        },
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.section),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.instantBook, style: label),
                          Text(
                            s.instantBookHint,
                            style: text.bodySmall?.copyWith(color: secondary),
                          ),
                        ],
                      ),
                    ),
                    GlassSwitch(
                      value: _f.instantBook,
                      semanticsLabel: s.instantBook,
                      onChanged: (v) => _update(_f.copyWith(instantBook: v)),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  // Clear as wide as its label; the main action takes the
                  // rest, so its label stays on one line.
                  OutlinedButton(
                    onPressed: _f.isEmpty
                        ? null
                        : () => _update(StayFilter.none),
                    child: Text(s.clear),
                  ),
                  const SizedBox(width: AppSpace.group),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _f),
                      child: Text(
                        s.showStays(count),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// − | + stepper in one clear glass pill. The buttons inside drop their own
/// glass surface (the pill already is glass).
class _Stepper extends StatefulWidget {
  const _Stepper({required this.onMinus, required this.onPlus});

  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  State<_Stepper> createState() => _StepperState();
}

/// The whole pill swells like a held glass button while − or + is held.
class _StepperState extends State<_Stepper> {
  static final ButtonStyle _plain = ButtonStyle(
    backgroundBuilder: (context, states, child) => child!,
  );

  final _minus = WidgetStatesController();
  final _plus = WidgetStatesController();

  bool _pressed = false;

  // Only a change of the pressed state rebuilds: the buttons also report
  // other states (e.g. disabled) while they are being built.
  void _changed() {
    final pressed =
        _minus.value.contains(WidgetState.pressed) ||
        _plus.value.contains(WidgetState.pressed);
    if (pressed != _pressed) setState(() => _pressed = pressed);
  }

  @override
  void initState() {
    super.initState();
    _minus.addListener(_changed);
    _plus.addListener(_changed);
  }

  @override
  void dispose() {
    _minus.dispose();
    _plus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final _Stepper(:onMinus, :onPlus) = widget;
    return GlassPressSwell(
      pressed: _pressed,
      child: DecoratedBox(
        decoration: GlassDecor.clearSurface(
          context,
          borderRadius: BorderRadius.circular(22),
          // Glass like the theme buttons, not a bare rim.
          alpha: GlassMaterial.controlClearFillOf(dark: dark),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: s.fewerGuests,
              style: _plain,
              statesController: _minus,
              onPressed: onMinus,
              icon: const Icon(Icons.remove_rounded),
            ),
            SizedBox(
              height: 22,
              child: VerticalDivider(
                width: 1,
                color: GlassColors.hairlineFor(dark: dark),
              ),
            ),
            IconButton(
              tooltip: s.moreGuests,
              style: _plain,
              statesController: _plus,
              onPressed: onPlus,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
