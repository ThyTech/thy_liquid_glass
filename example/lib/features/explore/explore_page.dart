import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import '../../shared/section.dart';
import 'filters_sheet.dart';
import 'stay.dart';
import 'stay_detail_page.dart';
import 'stay_widgets.dart';

/// Explore tab: search, category chips, sort and the Filters sheet over a
/// grid of stays. The header is sticky glass; the grid scrolls behind it
/// and behind the floating nav bar.
class ExplorePage extends StatefulWidget {
  const ExplorePage({
    super.key,
    required this.saved,
    required this.onToggleSaved,
  });

  final Set<String> saved;
  final ValueChanged<String> onToggleSaved;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  StayCategory? _category;
  StayFilter _filter = StayFilter.none;
  String _query = '';
  bool _cheapestFirst = true;

  List<Stay> get _visible {
    final q = _query.trim().toLowerCase();
    final s = AppStrings.of(context);
    final list =
        sampleStays
            .where(
              (stay) =>
                  (_category == null || stay.category == _category) &&
                  _filter.matches(stay) &&
                  (q.isEmpty ||
                      stay.name.toLowerCase().contains(q) ||
                      stay.placeOf(s).toLowerCase().contains(q)),
            )
            .toList()
          ..sort(
            (a, b) => _cheapestFirst
                ? a.price.compareTo(b.price)
                : b.price.compareTo(a.price),
          );
    return list;
  }

  Future<void> _openFilters() async {
    final result = await showAppModalBottomSheet<StayFilter>(
      context: context,
      isScrollControlled: true,
      // FiltersSheet draws the handle in its header (close button in the
      // corner).
      showDragHandle: false,
      builder: (_) => FiltersSheet(initial: _filter),
    );
    if (result != null && mounted) setState(() => _filter = result);
  }

  void _openStay(Stay stay) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => StayDetailPage(
        stay: stay,
        saved: widget.saved.contains(stay.id),
        onToggleSaved: () => widget.onToggleSaved(stay.id),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final stays = _visible;
    return GlassStickyHeader(
      header: TabHeader(
        title: AppStrings.appName,
        trailing: IconButton(
          tooltip: s.profile,
          onPressed: () {},
          icon: const Icon(Icons.person_outline_rounded),
        ),
        bottom: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Swells like the glass buttons while touched.
            GlassTouchSwell(
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.searchHint,
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.group),
            _ChipsRow(
              category: _category,
              onCategory: (c) => setState(() => _category = c),
              cheapestFirst: _cheapestFirst,
              onSort: () => setState(() => _cheapestFirst = !_cheapestFirst),
              filtered: !_filter.isEmpty,
              onFilters: _openFilters,
            ),
          ],
        ),
      ),
      builder: (context, topInset) {
        if (stays.isEmpty) {
          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpace.page,
              topInset + AppSpace.section,
              AppSpace.page,
              AppSpace.navClearance,
            ),
            children: [
              _EmptyResults(
                onClear: () => setState(() {
                  _filter = StayFilter.none;
                  _category = null;
                }),
              ),
            ],
          );
        }
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(
            AppSpace.page,
            topInset + AppSpace.tight,
            AppSpace.page,
            AppSpace.navClearance,
          ),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisSpacing: AppSpace.page,
            crossAxisSpacing: AppSpace.page,
            childAspectRatio: 0.7,
          ),
          itemCount: stays.length,
          itemBuilder: (context, i) {
            final stay = stays[i];
            return _StayCard(
              stay: stay,
              saved: widget.saved.contains(stay.id),
              onToggleSaved: () => widget.onToggleSaved(stay.id),
              onTap: () => _openStay(stay),
            );
          },
        );
      },
    );
  }
}

class _ChipsRow extends StatelessWidget {
  const _ChipsRow({
    required this.category,
    required this.onCategory,
    required this.cheapestFirst,
    required this.onSort,
    required this.filtered,
    required this.onFilters,
  });

  final StayCategory? category;
  final ValueChanged<StayCategory?> onCategory;
  final bool cheapestFirst;
  final VoidCallback onSort;
  final bool filtered;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          // A held chip swells past the scroll view's edges: clip a little
          // outside them (into the page margin on the left, half the gap to
          // the sort button on the right) instead of at the edge.
          child: ClipRect(
            clipper: const _SwellRoom(),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  GlassChip(
                    label: s.all,
                    icon: Icons.grid_view_rounded,
                    selected: category == null,
                    onTap: () => onCategory(null),
                  ),
                  for (final c in StayCategory.values) ...[
                    const SizedBox(width: AppSpace.tight),
                    GlassChip(
                      label: c.labelOf(s),
                      icon: c.icon,
                      selected: category == c,
                      onTap: () => onCategory(c),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.tight),
        IconButton(
          tooltip: s.sortByPrice,
          onPressed: onSort,
          icon: Icon(
            cheapestFirst
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
          ),
        ),
        IconButton(
          tooltip: s.filters,
          onPressed: onFilters,
          icon: Badge(
            isLabelVisible: filtered,
            backgroundColor: GlassColors.primaryFor(dark: dark),
            smallSize: 8,
            child: const Icon(Icons.tune_rounded),
          ),
        ),
      ],
    );
  }
}

class _StayCard extends StatelessWidget {
  const _StayCard({
    required this.stay,
    required this.saved,
    required this.onToggleSaved,
    required this.onTap,
  });

  final Stay stay;
  final bool saved;
  final VoidCallback onToggleSaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final secondary = GlassColors.textSecondaryFor(dark: dark);
    const radius = BorderRadius.all(Radius.circular(AppSpace.radius));
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: stay.id,
                    child: StayArt(stay: stay),
                  ),
                  Positioned(
                    top: AppSpace.tight,
                    right: AppSpace.tight,
                    child: SaveButton(saved: saved, onPressed: onToggleSaved),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.tight),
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
              stay.placeOf(s),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: secondary),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    perNight(s, stay.price),
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: GlassColors.textFor(dark: dark),
                    ),
                  ),
                ),
                StayRating(rating: stay.rating, color: secondary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          Icons.travel_explore_rounded,
          size: 48,
          color: GlassColors.textSecondaryFor(dark: dark),
        ),
        const SizedBox(height: AppSpace.group),
        Text(
          s.noResults,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: GlassColors.textFor(dark: dark)),
        ),
        const SizedBox(height: AppSpace.section),
        OutlinedButton(onPressed: onClear, child: Text(s.clearFilters)),
      ],
    );
  }
}

/// Clip of the category chip row, a little outside the scroll view so a
/// held chip's swell is not cut off at its edge.
class _SwellRoom extends CustomClipper<Rect> {
  const _SwellRoom();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    -AppSpace.tight,
    -AppSpace.tight,
    size.width + AppSpace.tight / 2,
    size.height + AppSpace.tight,
  );

  @override
  bool shouldReclip(_SwellRoom oldClipper) => false;
}
