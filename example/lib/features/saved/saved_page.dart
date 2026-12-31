import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import '../../shared/section.dart';
import '../explore/stay.dart';
import '../explore/stay_detail_page.dart';
import '../explore/stay_widgets.dart';

/// Saved tab: the stays the user hearted, as glass list cards.
class SavedPage extends StatelessWidget {
  const SavedPage({
    super.key,
    required this.saved,
    required this.onToggleSaved,
    required this.onBrowse,
  });

  final Set<String> saved;
  final ValueChanged<String> onToggleSaved;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final stays = sampleStays.where((s) => saved.contains(s.id)).toList();
    return GlassStickyHeader(
      header: TabHeader(title: s.tabSaved),
      builder: (context, topInset) => ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpace.page,
          topInset + AppSpace.tight,
          AppSpace.page,
          AppSpace.navClearance,
        ),
        children: stays.isEmpty
            ? [_Empty(onBrowse: onBrowse)]
            : [
                for (final (i, stay) in stays.indexed)
                  GlassGroupTile(
                    last: i == stays.length - 1,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => StayDetailPage(
                          stay: stay,
                          saved: true,
                          onToggleSaved: () => onToggleSaved(stay.id),
                        ),
                      ),
                    ),
                    child: _SavedRow(
                      stay: stay,
                      onRemove: () => onToggleSaved(stay.id),
                    ),
                  ),
              ],
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.stay, required this.onRemove});

  final Stay stay;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox.square(
          dimension: 56,
          child: StayArt(
            stay: stay,
            iconSize: 24,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        const SizedBox(width: AppSpace.group),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stay.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: GlassColors.textFor(dark: dark),
                ),
              ),
              Text(
                '${stay.placeOf(s)} · ${perNight(s, stay.price)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(
                  color: GlassColors.textSecondaryFor(dark: dark),
                ),
              ),
            ],
          ),
        ),
        SaveButton(saved: true, onPressed: onRemove),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.section * 2),
      child: Column(
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: 48,
            color: GlassColors.textSecondaryFor(dark: dark),
          ),
          const SizedBox(height: AppSpace.group),
          Text(
            s.savedEmpty,
            style: text.titleMedium?.copyWith(
              color: GlassColors.textFor(dark: dark),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.savedEmptyHint,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(
              color: GlassColors.textSecondaryFor(dark: dark),
            ),
          ),
          const SizedBox(height: AppSpace.section),
          FilledButton(onPressed: onBrowse, child: Text(s.browseStays)),
        ],
      ),
    );
  }
}
