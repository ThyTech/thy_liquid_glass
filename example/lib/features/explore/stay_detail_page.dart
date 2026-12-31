import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import '../../shared/section.dart';
import 'stay.dart';
import 'stay_widgets.dart';

/// Stay details: picture with glass buttons on top, amenities, host card,
/// "Good to know" list and a floating glass reserve bar the page scrolls
/// behind.
class StayDetailPage extends StatefulWidget {
  const StayDetailPage({
    super.key,
    required this.stay,
    required this.saved,
    required this.onToggleSaved,
  });

  final Stay stay;
  final bool saved;
  final VoidCallback onToggleSaved;

  @override
  State<StayDetailPage> createState() => _StayDetailPageState();
}

class _StayDetailPageState extends State<StayDetailPage> {
  late bool _saved = widget.saved;

  static const double _heroHeight = 300;
  static const double _barHeight = 72;

  void _toggleSaved() {
    setState(() => _saved = !_saved);
    widget.onToggleSaved();
  }

  void _info(String title, String body) => showAppDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: Text(AppStrings.of(c).ok),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final stay = widget.stay;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final ink = GlassColors.textFor(dark: dark);
    final secondary = GlassColors.textSecondaryFor(dark: dark);
    final accent = GlassColors.primaryFor(dark: dark);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final heading = text.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      color: ink,
    );

    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(
              bottom: _barHeight + bottomInset + AppSpace.section * 2,
            ),
            children: [
              SizedBox(
                height: _heroHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: stay.id,
                      child: StayArt(
                        stay: stay,
                        iconSize: 72,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(AppSpace.radius + 10),
                        ),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.tight),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: s.back,
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                ),
                              ),
                              const Spacer(),
                              SaveButton(
                                saved: _saved,
                                onPressed: _toggleSaved,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.section,
                  AppSpace.page,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      stay.name,
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stay.placeOf(s),
                            style: text.bodyMedium?.copyWith(color: secondary),
                          ),
                        ),
                        StayRating(rating: stay.rating, color: secondary),
                      ],
                    ),
                    const SizedBox(height: AppSpace.section),
                    Text(s.offers, style: heading),
                    const SizedBox(height: AppSpace.group),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.section),
                      child: Wrap(
                        spacing: AppSpace.tight,
                        runSpacing: AppSpace.tight,
                        children: [
                          for (final a in stay.amenities)
                            GlassChip(label: a.labelOf(s), icon: a.icon),
                        ],
                      ),
                    ),
                    SectionCard(
                      child: Row(
                        children: [
                          _Avatar(name: stay.host, colors: stay.colors),
                          const SizedBox(width: AppSpace.group),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.hostedBy,
                                  style: text.labelSmall?.copyWith(
                                    color: secondary,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                Text(
                                  stay.host,
                                  style: text.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => ScaffoldMessenger.of(context)
                                .showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    content: Text(s.messageSent),
                                  ),
                                ),
                            icon: const Icon(
                              Icons.chat_bubble_rounded,
                              size: 18,
                            ),
                            label: Text(s.message),
                          ),
                        ],
                      ),
                    ),
                    Text(s.goodToKnow, style: heading),
                    const SizedBox(height: AppSpace.group),
                    SectionCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.page,
                      ),
                      child: Column(
                        children: [
                          for (final (i, (icon, title, body)) in [
                            (
                              Icons.schedule_rounded,
                              s.checkInOut,
                              s.checkInOutBody,
                            ),
                            (
                              Icons.description_outlined,
                              s.houseRules,
                              s.houseRulesBody,
                            ),
                            (
                              Icons.undo_rounded,
                              s.cancellation,
                              s.cancellationBody,
                            ),
                          ].indexed) ...[
                            if (i > 0) const RowDivider(),
                            SectionRow(
                              label: title,
                              leading: Icon(icon, color: accent),
                              trailing: Icon(
                                Icons.chevron_right_rounded,
                                color: secondary,
                              ),
                              onTap: () => _info(title, body),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: AppSpace.page,
            right: AppSpace.page,
            bottom: bottomInset + AppSpace.navGap,
            height: _barHeight,
            child: _ReserveBar(stay: stay),
          ),
        ],
      ),
    );
  }
}

/// Floating glass bar (own blur + lens distortion at the rim, like the nav
/// bar) with the price and the prominent Reserve button.
class _ReserveBar extends StatelessWidget {
  const _ReserveBar({required this.stay});

  final Stay stay;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blur = GlassAppearanceScope.of(context).blurOn;
    final text = Theme.of(context).textTheme;
    final ink = GlassColors.textFor(dark: dark);
    const r = _StayDetailPageState._barHeight / 2;
    return GlassLensDistortion(
      enabled: blur,
      radius: r,
      depth: r * 0.8,
      child: LiquidGlass(
        radius: r,
        blur: blur,
        grouped: false,
        sigma: 18,
        // Floating over the scrolling page: the overlay glass (follows
        // Transparency, light minimum blur), so the price stays readable
        // even at 100%.
        blurScale: GlassMaterial.barBlurScale,
        dark: dark,
        shadow: true,
        fill: GlassMaterial.barFill,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page + 6,
            0,
            AppSpace.tight,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      TextSpan(
                        children: [
                          TextSpan(
                            text: formatPrice(stay.price),
                            style: text.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          TextSpan(
                            text: ' ${s.perNight}',
                            style: text.bodySmall?.copyWith(
                              color: GlassColors.textSecondaryFor(dark: dark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.datesGuests(2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: GlassColors.textSecondaryFor(dark: dark),
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 18,
                  ),
                ),
                onPressed: () => showAppDialog<void>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(s.reserved),
                    content: Text(s.reservedBody(stay.name)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: Text(s.ok),
                      ),
                    ],
                  ),
                ),
                child: Text(s.reserve),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.colors});

  final String name;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: colors),
      ),
      child: Text(
        name.characters.first,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
      ),
    );
  }
}
