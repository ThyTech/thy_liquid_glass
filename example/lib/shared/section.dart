import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../core/app_space.dart';

/// A glass card with an optional caption above it, like an iOS grouped
/// list section. Owns the section gap below it.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.caption,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.page),
  });

  final String? caption;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (caption != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.page,
                0,
                AppSpace.page,
                AppSpace.group,
              ),
              child: Text(
                caption!,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: GlassColors.textSecondaryFor(dark: dark),
                  letterSpacing: 0.4,
                ),
              ),
            ),
          DecoratedBox(
            decoration: GlassDecor.clearSurface(
              context,
              borderRadius: BorderRadius.circular(AppSpace.radius),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

/// One row inside a [SectionCard]: label on the leading side, a control on
/// the trailing side. Rows are separated with [RowDivider].
class SectionRow extends StatefulWidget {
  const SectionRow({
    super.key,
    required this.label,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  State<SectionRow> createState() => _SectionRowState();
}

class _SectionRowState extends State<SectionRow> {
  bool _pressed = false;

  /// The pressed highlight reaches this far into the card padding on both
  /// sides, and stays this far (half) from the row's top and bottom.
  static const double _reach = AppSpace.tight;

  @override
  Widget build(BuildContext context) {
    final SectionRow(:label, :subtitle, :leading, :trailing, :onTap) = widget;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.group),
      child: Row(
        children: [
          if (leading != null) ...[
            leading,
            const SizedBox(width: AppSpace.group),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.bodyLarge?.copyWith(
                    color: GlassColors.textFor(dark: dark),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: text.bodySmall?.copyWith(
                      color: GlassColors.textSecondaryFor(dark: dark),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (onTap == null) return row;
    final radius = BorderRadius.circular(AppSpace.radius - _reach);
    // Pressed: a clear glass pill (like the segmented thumb) a little wider
    // than the row (into the card padding) and inset from its top and
    // bottom, like a macOS menu item, so it never touches the card edge or
    // the dividers. The tap area
    // stays the whole row. It is drawn above the glass card (an InkWell
    // around the row paints on the Material under the card, hidden by the
    // glass).
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -_reach,
              right: -_reach,
              top: _reach / 2,
              bottom: _reach / 2,
              child: AnimatedOpacity(
                opacity: _pressed ? 1 : 0,
                duration: const Duration(milliseconds: 120),
                // Clear glass pill like the segmented thumb.
                child: const GlassKnob(soft: true),
              ),
            ),
            row,
            Positioned(
              left: -_reach,
              right: -_reach,
              top: 0,
              bottom: 0,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  onHighlightChanged: (v) => setState(() => _pressed = v),
                  borderRadius: radius,
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared hairline between rows of a card.
class RowDivider extends StatelessWidget {
  const RowDivider({super.key});

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    color: GlassColors.hairlineFor(
      dark: Theme.of(context).brightness == Brightness.dark,
    ),
  );
}

/// Large page title row used at the top of every tab.
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: GlassColors.textFor(dark: dark),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Top of a tab: safe area, the [PageTitle] and optional extra content
/// (search, chips). Used as the [GlassStickyHeader] header.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.trailing, this.bottom});

  final String title;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.page,
          AppSpace.tight,
          AppSpace.page,
          AppSpace.group,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageTitle(title: title, trailing: trailing),
            if (bottom != null) ...[
              const SizedBox(height: AppSpace.group),
              bottom!,
            ],
          ],
        ),
      ),
    );
  }
}
