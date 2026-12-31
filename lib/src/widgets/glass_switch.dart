import 'dart:async';

import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/glass_colors.dart';
import 'glass_knob.dart';
import 'glass_progress_bar.dart';
import 'liquid_glass.dart';

/// iOS 26 style switch: a pill track that fills with [activeColor] when on
/// and a floating glass pill thumb ([GlassKnob]) a little taller than the
/// track. The thumb lifts into a clear lens while pressed, can be dragged
/// and lands with a small liquid bounce (plain slide in the Standard look).
///
/// Tap or drag to toggle; Space/Enter toggles it from the keyboard.
class GlassSwitch extends StatefulWidget {
  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.trackColor,
    this.semanticsLabel,
  });

  /// Total size: the track and room for the thumb.
  static const Size size = Size(64, 32);
  static const Size _track = Size(64, 28);

  /// Thumb at rest: inside the track, [_inset] from its edges. Pressed, it
  /// lifts into a glass bubble past the track ([GlassKnob.insetLiftScale]).
  static const Size _thumb = Size(38, 24);
  static const double _inset = 2;

  final bool value;

  /// Null = disabled (dimmed, no gestures).
  final ValueChanged<bool>? onChanged;

  /// Track color when on; null = [GlassColors.success] (iOS green).
  final Color? activeColor;

  /// Track color when off; null = iOS system grey
  /// ([GlassProgressBar.systemTrack]).
  final Color? trackColor;
  final String? semanticsLabel;

  @override
  State<GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<GlassSwitch>
    with SingleTickerProviderStateMixin {
  // Progress of the slide from [_from] to [_to] (1 = landed).
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late double _from = widget.value ? 1 : 0;
  late double _to = _from;

  /// Thumb position while dragged (0 = off, 1 = on).
  double? _drag;
  bool _pressed = false;

  /// Glass: lands with a small bounce. Standard: plain slide.
  Curve get _curve =>
      GlassMaterial.solid ? Curves.easeOutCubic : Curves.easeOutBack;

  double get _pos =>
      _drag ?? _from + (_to - _from) * _curve.transform(_c.value);

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(GlassSwitch old) {
    super.didUpdateWidget(old);
    if (_drag == null && old.value != widget.value) {
      _slideTo(widget.value);
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _slideTo(bool on) {
    _from = _pos;
    _drag = null;
    _to = on ? 1 : 0;
    _c.forward(from: 0);
  }

  void _toggle() {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    widget.onChanged!(!widget.value);
  }

  /// After a tap the thumb stays lifted while it slides over, then settles.
  Timer? _settle;

  void _press(bool on, {bool later = false}) {
    _settle?.cancel();
    if (!on && later) {
      _settle = Timer(GlassKnob.settleDelay, () => _press(false));
      return;
    }
    if (mounted && _pressed != on) setState(() => _pressed = on);
  }

  /// Left edge of the thumb when off (inside the track).
  double get _start =>
      (GlassSwitch.size.width - GlassSwitch._track.width) / 2 +
      GlassSwitch._inset;

  double get _travel =>
      GlassSwitch._track.width -
      GlassSwitch._inset * 2 -
      GlassSwitch._thumb.width;

  void _dragUpdate(DragUpdateDetails d) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dx = d.primaryDelta! / _travel;
    setState(
      () => _drag = ((_drag ?? _pos) + (rtl ? -dx : dx)).clamp(0.0, 1.0),
    );
  }

  void _dragEnd() {
    final on = (_drag ?? _pos) >= 0.5;
    _press(false);
    _slideTo(on);
    if (on != widget.value && _enabled) {
      HapticFeedback.lightImpact();
      widget.onChanged!(on);
      // A parent that keeps the old value gets the thumb back after its
      // rebuild (which runs before this callback).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _drag == null && _to != (widget.value ? 1 : 0)) {
          _slideTo(widget.value);
        }
      });
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyDownEvent &&
        (e.logicalKey == LogicalKeyboardKey.space ||
            e.logicalKey == LogicalKeyboardKey.enter)) {
      _toggle();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = widget.activeColor ?? GlassColors.success;
    final off = widget.trackColor ?? GlassProgressBar.systemTrack(dark: dark);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const size = GlassSwitch.size;
    const track = GlassSwitch._track;
    const thumb = GlassSwitch._thumb;

    return Semantics(
      toggled: widget.value,
      enabled: _enabled,
      label: widget.semanticsLabel,
      onTap: _enabled ? _toggle : null,
      child: Focus(
        canRequestFocus: _enabled,
        onKeyEvent: _onKey,
        child: Opacity(
          opacity: _enabled ? 1 : 0.5,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // The travel is short (24 dp): count the touch slop as movement.
            dragStartBehavior: DragStartBehavior.down,
            onTapDown: _enabled ? (_) => _press(true) : null,
            onTapCancel: _enabled ? () => _press(false) : null,
            onTapUp: _enabled
                ? (_) {
                    _press(false, later: true);
                    _toggle();
                  }
                : null,
            onHorizontalDragStart: _enabled
                ? (_) {
                    _c.stop();
                    _drag = _pos;
                    _press(true);
                  }
                : null,
            onHorizontalDragUpdate: _enabled ? _dragUpdate : null,
            onHorizontalDragEnd: _enabled ? (_) => _dragEnd() : null,
            onHorizontalDragCancel: _enabled ? _dragEnd : null,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final p = _pos;
                final x = _start + _travel * p;
                return SizedBox.fromSize(
                  size: size,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      SizedBox.fromSize(
                        size: track,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            shape: const StadiumBorder(),
                            color: Color.lerp(off, on, p.clamp(0.0, 1.0)),
                          ),
                        ),
                      ),
                      Positioned(
                        left: rtl ? null : x,
                        right: rtl ? x : null,
                        width: thumb.width,
                        height: thumb.height,
                        child: GlassKnob(
                          lifted: _pressed,
                          liftScale: GlassKnob.insetLiftScale,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
