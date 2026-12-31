import 'package:flutter/material.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

import '../../core/app_space.dart';
import '../../core/app_strings.dart';
import '../../shared/section.dart';

enum _Range { day, week, month }

/// Controls tab: every glass control of the package side by side, like the
/// iOS 26 controls: segmented control, switches, sliders, buttons, progress.
class ControlsPage extends StatefulWidget {
  const ControlsPage({super.key});

  @override
  State<ControlsPage> createState() => _ControlsPageState();
}

class _ControlsPageState extends State<ControlsPage> {
  _Range _range = _Range.day;
  bool _notifications = true;
  bool _lowPower = false;
  double _continuous = 0.5;
  double _stepped = 0.75;
  bool _liked = false;

  void _tapped(String what) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${AppStrings.of(context).tapped}: $what'),
      ),
    );

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    final secondary = GlassColors.textSecondaryFor(dark: dark);
    final valueStyle = text.bodyMedium?.copyWith(color: secondary);

    Widget sliderRow(String label, double value, Widget slider) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.tight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: text.bodyLarge?.copyWith(
                    color: GlassColors.textFor(dark: dark),
                  ),
                ),
              ),
              Text(s.percent(value), style: valueStyle),
            ],
          ),
          slider,
        ],
      ),
    );

    return GlassStickyHeader(
      header: TabHeader(title: s.tabControls),
      builder: (context, topInset) => ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpace.page,
          topInset + AppSpace.tight,
          AppSpace.page,
          AppSpace.navClearance,
        ),
        children: [
          SectionCard(
            caption: s.segmented,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.group,
              vertical: AppSpace.page + 2,
            ),
            child: GlassSegmentedControl<_Range>(
              floatingThumb: true,
              segments: [
                GlassSegment(value: _Range.day, label: s.day),
                GlassSegment(value: _Range.week, label: s.week),
                GlassSegment(value: _Range.month, label: s.month),
              ],
              selected: _range,
              onChanged: (r) => setState(() => _range = r),
            ),
          ),
          SectionCard(
            caption: s.switches,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: Column(
              children: [
                SectionRow(
                  label:
                      '${s.notifications} '
                      '(${s.onOff(_notifications)})',
                  trailing: GlassSwitch(
                    value: _notifications,
                    semanticsLabel: s.notifications,
                    onChanged: (v) => setState(() => _notifications = v),
                  ),
                ),
                const RowDivider(),
                SectionRow(
                  label: '${s.lowPower} (${s.onOff(_lowPower)})',
                  trailing: GlassSwitch(
                    value: _lowPower,
                    semanticsLabel: s.lowPower,
                    onChanged: (v) => setState(() => _lowPower = v),
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            caption: s.sliders,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.page,
              vertical: AppSpace.tight,
            ),
            child: Column(
              children: [
                sliderRow(
                  s.continuous,
                  _continuous,
                  GlassSlider(
                    value: _continuous,
                    semanticsLabel: s.continuous,
                    onChanged: (v) => setState(() => _continuous = v),
                  ),
                ),
                const RowDivider(),
                sliderRow(
                  s.stepped,
                  _stepped,
                  GlassSlider(
                    value: _stepped,
                    divisions: 4,
                    semanticsLabel: s.stepped,
                    onChanged: (v) => setState(() => _stepped = v),
                  ),
                ),
              ],
            ),
          ),
          SectionCard(
            caption: s.buttons,
            child: Wrap(
              spacing: AppSpace.group,
              runSpacing: AppSpace.group,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => _tapped(s.regularGlass),
                  child: Text(s.regularGlass),
                ),
                IconButton(
                  tooltip: s.like,
                  onPressed: () => setState(() => _liked = !_liked),
                  icon: Icon(
                    _liked ? Icons.favorite : Icons.favorite_border,
                    color: _liked ? GlassColors.error : null,
                  ),
                ),
                FilledButton(
                  onPressed: () => _tapped(s.prominent),
                  child: Text(s.prominent),
                ),
              ],
            ),
          ),
          SectionCard(
            caption: s.progress,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(s.uploading, style: valueStyle)),
                    Text(s.percent(_continuous), style: valueStyle),
                  ],
                ),
                const SizedBox(height: AppSpace.tight),
                GlassProgressBar(
                  value: _continuous,
                  color: GlassColors.primaryFor(dark: dark),
                  semanticsLabel: s.uploading,
                ),
                const SizedBox(height: AppSpace.page),
                Text(s.syncing, style: valueStyle),
                const SizedBox(height: AppSpace.tight),
                GlassProgressBar(
                  value: null,
                  color: GlassColors.primaryFor(dark: dark),
                  semanticsLabel: s.syncing,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
