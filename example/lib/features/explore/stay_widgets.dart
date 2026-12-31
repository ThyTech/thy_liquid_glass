import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import 'stay.dart';

/// The stay's "photo": its gradient with a large icon.
class StayArt extends StatelessWidget {
  const StayArt({
    super.key,
    required this.stay,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppSpace.radius),
    ),
    this.iconSize = 44,
  });

  final Stay stay;
  final BorderRadius borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: stay.colors,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              right: -iconSize * 0.4,
              bottom: -iconSize * 0.4,
              child: Icon(
                stay.icon,
                size: iconSize * 2.6,
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            Center(
              child: Icon(
                stay.icon,
                size: iconSize,
                color: Colors.white.withValues(alpha: 0.92),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Heart button: a clear glass circle (theme IconButton). Red when saved;
/// the tooltip says what a tap does.
class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.saved, required this.onPressed});

  final bool saved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return IconButton(
      tooltip: saved ? s.unsave : s.save,
      onPressed: onPressed,
      icon: Icon(
        saved ? Icons.favorite : Icons.favorite_border,
        color: saved ? GlassColors.error : null,
      ),
    );
  }
}

/// Rating with a star icon.
class StayRating extends StatelessWidget {
  const StayRating({super.key, required this.rating, this.color});

  final double rating;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 16, color: color),
        const SizedBox(width: 2),
        Text(rating.toStringAsFixed(2), style: style),
      ],
    );
  }
}

/// Pill chip for amenities and categories: the package's chip decoration
/// (selected = tinted lens, other = clear glass). Tappable chips react like
/// the glass buttons: the press glow, and a glass bubble swell while held.
class GlassChip extends StatefulWidget {
  const GlassChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<GlassChip> createState() => _GlassChipState();
}

class _GlassChipState extends State<GlassChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final GlassChip(:label, :icon, :selected, :onTap) = widget;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = GlassColors.primaryFor(dark: dark);
    final color = selected
        ? GlassDecor.selectedLabel(context, tint)
        : GlassColors.textFor(dark: dark);
    const radius = BorderRadius.all(Radius.circular(20));
    final decoration = GlassDecor.chip(
      context,
      selected: selected,
      selectedColor: tint,
      color: tint,
      borderRadius: radius,
      // Glass like the theme buttons, not a bare rim.
      alpha: GlassMaterial.controlClearFillOf(dark: dark),
    );
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) {
      return DecoratedBox(decoration: decoration, child: content);
    }
    final solid = GlassMaterial.solid;
    // Own transparent Material: the glass is painted with Ink and the press
    // glow on top of it, all inside the swell (an InkWell alone paints on
    // the Material below, under the glass and outside the swell).
    return Semantics(
      button: true,
      selected: selected,
      child: GlassPressSwell(
        pressed: _pressed,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: decoration,
            child: InkWell(
              onTap: onTap,
              onHighlightChanged: (v) => setState(() => _pressed = v),
              borderRadius: radius,
              splashFactory: solid ? null : GlassPressGlow.splashFactory,
              highlightColor: solid ? null : Colors.transparent,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
