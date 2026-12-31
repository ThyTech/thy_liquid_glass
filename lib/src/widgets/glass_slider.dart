import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/glass_colors.dart';
import 'glass_knob.dart';
import 'glass_progress_bar.dart';

/// iOS 26 style slider: thin system track, accent fill up to the thumb and a
/// floating glass pill thumb ([GlassKnob]) that lifts and turns into a clear
/// lens while it is dragged. The track shows through the thumb.
///
/// Tap anywhere on the track to jump there, or drag. With [divisions] the
/// value snaps to that many equal steps (a light haptic tick on each step).
/// Arrow keys and screen readers move it by one step (or 10% without
/// [divisions]).
class GlassSlider extends StatefulWidget {
  const GlassSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.activeColor,
    this.trackColor,
    this.trackHeight = 4,
    this.thumbSize = const Size(38, 24),
    this.semanticsLabel,
    this.semanticFormatterCallback,
  }) : assert(max > min),
       assert(divisions == null || divisions > 0);

  final double value;

  /// Null = disabled (dimmed, no gestures).
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final double min, max;

  /// Number of equal steps; null = continuous.
  final int? divisions;

  /// Fill color; null = [GlassColors.primaryFor] the theme brightness.
  final Color? activeColor;

  /// Track color; null = iOS system grey ([GlassProgressBar.systemTrack]).
  final Color? trackColor;
  final double trackHeight;

  /// Thumb size at rest; it grows about 30% while dragged.
  final Size thumbSize;
  final String? semanticsLabel;

  /// Text read by screen readers for a value; null = percent of the range.
  final String Function(double value)? semanticFormatterCallback;

  @override
  State<GlassSlider> createState() => _GlassSliderState();
}

class _GlassSliderState extends State<GlassSlider> {
  /// A drag is running.
  bool _active = false;

  /// The thumb is a lifted bubble: from the first touch (also held still)
  /// until the finger leaves, and briefly after a tap.
  bool _lifted = false;
  Timer? _settle;

  void _lift(bool on, {bool later = false}) {
    _settle?.cancel();
    if (!on && later) {
      _settle = Timer(GlassKnob.settleDelay, () => _lift(false));
      return;
    }
    if (mounted && _lifted != on) setState(() => _lifted = on);
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  bool get _enabled => widget.onChanged != null;

  double get _t =>
      ((widget.value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  /// Fraction of the range moved by one key press / screen reader action.
  double get _step => widget.divisions == null ? 0.1 : 1 / widget.divisions!;

  double _snap(double t) {
    final d = widget.divisions;
    final c = t.clamp(0.0, 1.0);
    return d == null ? c : (c * d).round() / d;
  }

  double _valueAt(double t) => widget.min + (widget.max - widget.min) * t;

  void _set(double t) {
    final v = _valueAt(_snap(t));
    if (v == widget.value) return;
    if (widget.divisions != null) HapticFeedback.selectionClick();
    widget.onChanged?.call(v);
  }

  double _tAt(Offset local, double width) {
    final travel = width - widget.thumbSize.width;
    var t = (local.dx - widget.thumbSize.width / 2) / travel;
    if (Directionality.of(context) == TextDirection.rtl) t = 1 - t;
    return t;
  }

  void _start(Offset local, double width) {
    _lift(true);
    setState(() => _active = true);
    widget.onChangeStart?.call(widget.value);
    _set(_tAt(local, width));
  }

  void _jump(Offset local, double width) {
    widget.onChangeStart?.call(widget.value);
    final v = _valueAt(_snap(_tAt(local, width)));
    _set(_tAt(local, width));
    widget.onChangeEnd?.call(v);
  }

  void _end() {
    _lift(false);
    if (!_active) return;
    setState(() => _active = false);
    widget.onChangeEnd?.call(widget.value);
  }

  void _nudge(double by) {
    if (!_enabled) return;
    _set(_t + by);
  }

  String _label(double t) {
    final f = widget.semanticFormatterCallback;
    return f != null ? f(_valueAt(t)) : '${(t * 100).round()}%';
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.arrowUp) {
      _nudge(rtl && k == LogicalKeyboardKey.arrowRight ? -_step : _step);
    } else if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowDown) {
      _nudge(rtl && k == LogicalKeyboardKey.arrowLeft ? _step : -_step);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.activeColor ?? GlassColors.primaryFor(dark: dark);
    final thumb = widget.thumbSize;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final t = _t;

    return Semantics(
      slider: true,
      enabled: _enabled,
      label: widget.semanticsLabel,
      value: _label(t),
      increasedValue: _label(_snap(t + _step)),
      decreasedValue: _label(_snap(t - _step)),
      onIncrease: _enabled ? () => _nudge(_step) : null,
      onDecrease: _enabled ? () => _nudge(-_step) : null,
      child: Focus(
        canRequestFocus: _enabled,
        onKeyEvent: _onKey,
        child: Opacity(
          opacity: _enabled ? 1 : 0.5,
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final travel = w - thumb.width;
              final cx = thumb.width / 2 + travel * t;
              final left = rtl
                  ? w - cx - thumb.width / 2
                  : cx - thumb.width / 2;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                // A touch lifts the thumb (also held still); a tap jumps
                // and the bubble settles after it.
                onTapDown: _enabled ? (_) => _lift(true) : null,
                onTapCancel: _enabled ? () => _lift(false, later: true) : null,
                onTapUp: _enabled
                    ? (d) {
                        _jump(d.localPosition, w);
                        _lift(false, later: true);
                      }
                    : null,
                onHorizontalDragStart: _enabled
                    ? (d) => _start(d.localPosition, w)
                    : null,
                onHorizontalDragUpdate: _enabled
                    ? (d) => _set(_tAt(d.localPosition, w))
                    : null,
                onHorizontalDragEnd: _enabled ? (_) => _end() : null,
                onHorizontalDragCancel: _enabled ? _end : null,
                child: SizedBox(
                  width: w,
                  // Room for the lifted thumb so it never covers a neighbour.
                  height: thumb.height * 1.3 + 4,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      // Fill ends under the thumb center (the thumb is glass,
                      // so the end of the fill shows through it).
                      ExcludeSemantics(
                        child: GlassProgressBar(
                          value: cx / w,
                          color: color,
                          trackColor: widget.trackColor,
                          height: widget.trackHeight,
                          duration: Duration.zero,
                        ),
                      ),
                      Positioned(
                        left: left,
                        width: thumb.width,
                        height: thumb.height,
                        child: GlassKnob(lifted: _lifted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
