import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'omni_debug_overlay_config.dart';
import 'omni_pixel_core.dart';

/// A floating, draggable debug bubble that reports what OmniPixel resolved
/// for the current screen.
///
/// Drag it anywhere; it springs to the nearest side edge on release, like a
/// Messenger chat head. Tap it to expand a live readout — screen size,
/// orientation, platform, the design frame that was selected, device class,
/// breakpoints, `scale`, `multiplier` and aspect ratio. Tap again to
/// collapse.
///
/// The usual way to get one is the flag on `OmniBuilder`:
///
/// ```dart
/// OmniBuilder(
///   devices: const [OmniDevices.iphone17],
///   debugOverlay: true,
///   child: child!,
/// )
/// ```
///
/// You can also place it yourself if you drive `OmniPixel.init` by hand.
/// Give it a full-screen slot — it positions itself inside whatever box it
/// is handed:
///
/// ```dart
/// Stack(
///   children: [
///     myApp,
///     const Positioned.fill(child: OmniDebugOverlay()),
///   ],
/// )
/// ```
///
/// It never throws when OmniPixel is uninitialized — that state is exactly
/// what you want the overlay to tell you about, so it renders as a message
/// instead.
///
/// Everything about the overlay is sized in raw logical pixels, never
/// `.opx`. A ruler that shrinks with the thing it measures is useless.
class OmniDebugOverlay extends StatefulWidget {
  /// Appearance and behavior. See [OmniDebugOverlayConfig].
  final OmniDebugOverlayConfig config;

  const OmniDebugOverlay({
    super.key,
    this.config = OmniDebugOverlayConfig.defaults,
  });

  @override
  State<OmniDebugOverlay> createState() => _OmniDebugOverlayState();
}

class _OmniDebugOverlayState extends State<OmniDebugOverlay>
    with TickerProviderStateMixin {
  /// Position as a fraction of the travel available on each axis, never as
  /// pixels. That way a rotation or a window resize needs no re-clamp pass:
  /// a bubble parked at `dx == 1` stays glued to the right edge at any
  /// size.
  late Offset _fraction;

  /// Travel distance in pixels on each axis, refreshed on every layout.
  /// Used to convert a drag delta into a fraction delta.
  double _travelX = 0;
  double _travelY = 0;

  bool _expanded = false;

  late final AnimationController _snap;
  late final AnimationController _panel;
  Offset _snapFrom = Offset.zero;
  Offset _snapTo = Offset.zero;

  static const Duration _panelDuration = Duration(milliseconds: 180);

  @override
  void initState() {
    super.initState();
    _fraction = _fractionForCorner(widget.config.initialCorner);
    _snap = AnimationController(
      vsync: this,
      duration: widget.config.snapDuration,
    )..addListener(_onSnapTick);
    _panel = AnimationController(vsync: this, duration: _panelDuration);
  }

  @override
  void dispose() {
    _snap.dispose();
    _panel.dispose();
    super.dispose();
  }

  static Offset _fractionForCorner(OmniDebugCorner corner) => switch (corner) {
        OmniDebugCorner.topLeft => const Offset(0, 0),
        OmniDebugCorner.topRight => const Offset(1, 0),
        OmniDebugCorner.bottomLeft => const Offset(0, 1),
        OmniDebugCorner.bottomRight => const Offset(1, 1),
      };

  // --------------------------------------------------------------------------
  // Gestures
  // --------------------------------------------------------------------------

  void _onSnapTick() {
    // The curve is applied by hand rather than through a CurvedAnimation,
    // which only gained a dispose() contract in Flutter 3.13 — this package
    // supports 3.10.
    final t = widget.config.snapCurve.transform(_snap.value);
    setState(() => _fraction = Offset.lerp(_snapFrom, _snapTo, t)!);
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      _panel.forward();
    } else {
      _panel.reverse();
    }
  }

  void _onPanStart(DragStartDetails details) => _snap.stop();

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      final dx = _travelX > 0 ? details.delta.dx / _travelX : 0.0;
      final dy = _travelY > 0 ? details.delta.dy / _travelY : 0.0;
      _fraction = Offset(
        (_fraction.dx + dx).clamp(0.0, 1.0),
        (_fraction.dy + dy).clamp(0.0, 1.0),
      );
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (!widget.config.snapToEdge) return;
    _snapFrom = _fraction;
    _snapTo = Offset(_fraction.dx < 0.5 ? 0.0 : 1.0, _fraction.dy);
    if (_snapFrom == _snapTo) return;
    _snap
      ..duration = widget.config.snapDuration
      ..value = 0
      ..forward();
  }

  // --------------------------------------------------------------------------
  // Build
  // --------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    // Both guards below are load-bearing, each for a different placement:
    //
    //  * Wrapping MaterialApp there is no Directionality at all (it comes
    //    from Localizations, which lives inside WidgetsApp) and no
    //    DefaultTextStyle either.
    //  * Inside MaterialApp.builder the ambient DefaultTextStyle is
    //    MaterialApp's _errorTextStyle — 48 px red bold underlined.
    //
    // The plain DefaultTextStyle constructor replaces rather than merges,
    // and every field is spelled out so a later switch to .merge cannot let
    // the error style leak back in.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: TextStyle(
          color: config.foregroundColor,
          fontSize: config.fontSize,
          fontFamily: config.fontFamily,
          fontWeight: FontWeight.w400,
          fontStyle: FontStyle.normal,
          decoration: TextDecoration.none,
          height: 1.35,
        ),
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        child: LayoutBuilder(builder: _buildInBox),
      ),
    );
  }

  Widget _buildInBox(BuildContext context, BoxConstraints constraints) {
    final config = widget.config;

    // viewPadding, not padding: the bubble should keep clear of the notch
    // and the home indicator, but must not jump when the keyboard opens.
    final viewPadding =
        MediaQuery.maybeViewPaddingOf(context) ?? EdgeInsets.zero;
    final insets = EdgeInsets.fromLTRB(
      viewPadding.left + config.margin,
      viewPadding.top + config.margin,
      viewPadding.right + config.margin,
      viewPadding.bottom + config.margin,
    );

    final bounded =
        constraints.hasBoundedWidth && constraints.hasBoundedHeight;
    final boxWidth = bounded
        ? math.max(0.0, constraints.maxWidth - insets.horizontal)
        : config.panelWidth;
    final boxHeight = bounded
        ? math.max(0.0, constraints.maxHeight - insets.vertical)
        : double.infinity;

    final bubbleSize = bounded
        ? math.min(config.bubbleSize, math.min(boxWidth, boxHeight))
        : config.bubbleSize;
    _travelX = math.max(0.0, boxWidth - bubbleSize);
    _travelY = bounded ? math.max(0.0, boxHeight - bubbleSize) : 0.0;

    final compact = boxWidth < 220;

    return Padding(
      padding: insets,
      child: AnimatedBuilder(
        animation: _panel,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_panel.value);
          // The panel subtree is only built once it is at least partly
          // visible, so a collapsed overlay reads no OmniPixel state at all.
          final child = t == 0
              ? _buildBubble(bubbleSize)
              : _buildPanel(boxWidth, boxHeight, compact, t);
          return Align(alignment: _alignmentFor(t > 0), child: child);
        },
      ),
    );
  }

  /// Where the overlay sits inside the padded box.
  ///
  /// [Align] maps `-1..1` onto the space left over after the child is
  /// measured, which is exactly the travel the drag math uses — so the two
  /// stay in sync for free, and the child can never be placed outside the
  /// box.
  Alignment _alignmentFor(bool expanded) {
    final y = (_fraction.dy * 2 - 1).clamp(-1.0, 1.0);
    if (expanded) {
      // Parked on the right: the panel's right edge lines up with the right
      // margin, and vice versa. No bubble/panel overlap math needed.
      return Alignment(_fraction.dx < 0.5 ? -1.0 : 1.0, y);
    }
    return Alignment((_fraction.dx * 2 - 1).clamp(-1.0, 1.0), y);
  }

  Widget _buildBubble(double size) {
    final config = widget.config;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: Opacity(
        opacity: config.opacity,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: config.bubbleColor,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            config.label,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: config.foregroundColor,
              fontSize: config.fontSize + 2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(
    double boxWidth,
    double boxHeight,
    bool compact,
    double t,
  ) {
    final config = widget.config;
    final width = math.min(config.panelWidth, boxWidth);
    final padding = compact ? 8.0 : 12.0;
    final alignment = _alignmentFor(true);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: Opacity(
        // Fades and grows out of the corner the bubble was parked in.
        opacity: config.opacity * t,
        child: Transform.scale(
          scale: 0.85 + 0.15 * t,
          alignment: alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: boxHeight),
            child: SizedBox(
              width: width,
              child: Container(
                padding: EdgeInsets.all(padding),
                decoration: BoxDecoration(
                  color: config.panelColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(),
                      SizedBox(height: padding * 0.5),
                      ..._body(compact),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final config = widget.config;
    return Row(
      children: [
        Expanded(
          child: Text(
            config.label,
            maxLines: 1,
            style: TextStyle(
              color: config.accentColor,
              fontSize: config.fontSize + 1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text('tap to close', style: TextStyle(color: config.foregroundColor)),
      ],
    );
  }

  /// The live readout — or an explanation of why there is nothing to read.
  ///
  /// Every `OmniPixel.instance` getter throws when the singleton has not
  /// been configured, so this checks [OmniPixel.isInitialized] first and
  /// touches no getter at all in that case.
  List<Widget> _body(bool compact) {
    final config = widget.config;
    if (!OmniPixel.isInitialized) {
      return [
        Text(
          'OmniPixel is not initialized.',
          softWrap: true,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: config.foregroundColor),
        ),
        Text(
          'Wrap your app in OmniBuilder.',
          softWrap: true,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: config.foregroundColor),
        ),
      ];
    }

    final omni = OmniPixel.instance;
    final design = omni.designDevice;
    final breakpoints = omni.breakpoints;
    final labelWidth = compact ? 62.0 : 78.0;

    return [
      _row(labelWidth, 'screen',
          '${omni.width.toStringAsFixed(0)} x ${omni.height.toStringAsFixed(0)}'),
      _row(labelWidth, 'orientation',
          omni.isPortrait ? 'portrait' : 'landscape'),
      _row(labelWidth, 'platform', omni.platform.name),
      _row(labelWidth, 'design', design.name),
      _row(labelWidth, 'frame',
          '${design.width.toStringAsFixed(0)} x ${design.height.toStringAsFixed(0)}'),
      _row(labelWidth, 'device type', omni.deviceType.name),
      _row(
        labelWidth,
        'breakpoints',
        '${breakpoints.maxWatch.toStringAsFixed(0)} / '
            '${breakpoints.maxMobile.toStringAsFixed(0)} / '
            '${breakpoints.maxTablet.toStringAsFixed(0)}',
      ),
      _row(labelWidth, 'scale', omni.scale.toStringAsFixed(4)),
      _row(labelWidth, 'multiplier', omni.multiplier.toStringAsFixed(2)),
      _row(labelWidth, 'aspect', omni.aspectRatio.toStringAsFixed(3)),
    ];
  }

  Widget _row(double labelWidth, String label, String value) {
    final config = widget.config;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(color: config.foregroundColor),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: config.accentColor),
            ),
          ),
        ],
      ),
    );
  }
}
