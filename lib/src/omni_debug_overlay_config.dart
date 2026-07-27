import 'package:flutter/widgets.dart';

/// Where the debug bubble sits before it has been dragged.
enum OmniDebugCorner {
  /// Top-left corner.
  topLeft,

  /// Top-right corner.
  topRight,

  /// Bottom-left corner.
  bottomLeft,

  /// Bottom-right corner (the default).
  bottomRight,
}

/// Appearance and behavior of `OmniDebugOverlay`.
///
/// Every value is in **raw logical pixels**, never `.opx` — the overlay is
/// the instrument, not the specimen. An overlay that shrank and grew with
/// the multiplier you are debugging would be useless exactly when you need
/// it.
///
/// ```dart
/// OmniBuilder(
///   devices: const [OmniDevices.iphone17],
///   debugOverlay: true,
///   debugOverlayConfig: const OmniDebugOverlayConfig(
///     initialCorner: OmniDebugCorner.topLeft,
///     label: 'px',
///   ),
///   child: child!,
/// )
/// ```
class OmniDebugOverlayConfig {
  /// Corner the bubble starts in. It stays wherever you drag it after that.
  final OmniDebugCorner initialCorner;

  /// Text drawn inside the collapsed bubble and in the panel header.
  /// A short string — there is no icon, because `Icons` is Material-only
  /// and this package never imports Material.
  final String label;

  /// Background of the collapsed bubble.
  final Color bubbleColor;

  /// Background of the expanded panel.
  final Color panelColor;

  /// Text color for labels and the bubble.
  final Color foregroundColor;

  /// Text color for metric values and the panel header.
  final Color accentColor;

  /// Opacity applied to the whole overlay, so you can still see the UI
  /// underneath it.
  final double opacity;

  /// Diameter of the collapsed bubble, in logical pixels.
  final double bubbleSize;

  /// Preferred width of the expanded panel. Clamped down on screens too
  /// narrow to fit it.
  final double panelWidth;

  /// Gap kept between the overlay and the edges of the safe area.
  final double margin;

  /// Font size for the panel rows. The bubble label uses a slightly
  /// larger size derived from this.
  final double fontSize;

  /// Font family for the overlay. Monospace keeps the metric columns
  /// aligned.
  final String fontFamily;

  /// Whether releasing a drag springs the bubble to the nearest side edge,
  /// Messenger-style. `false` leaves it exactly where you dropped it.
  final bool snapToEdge;

  /// Duration of the edge-snap animation.
  final Duration snapDuration;

  /// Curve of the edge-snap animation.
  final Curve snapCurve;

  /// Whether the overlay is allowed to render in release builds.
  ///
  /// Defaults to `false`: `debugOverlay: true` is exactly the kind of line
  /// that survives to production, and a floating debug bubble in a shipped
  /// app is not recoverable. Profile builds always show it, so you can
  /// still check the overlay is not costing frames.
  final bool showInReleaseMode;

  const OmniDebugOverlayConfig({
    this.initialCorner = OmniDebugCorner.bottomRight,
    this.label = 'omni',
    this.bubbleColor = const Color(0xFF16181D),
    this.panelColor = const Color(0xFF16181D),
    this.foregroundColor = const Color(0xFFE6E8EC),
    this.accentColor = const Color(0xFF7C9CFF),
    this.opacity = 0.92,
    this.bubbleSize = 56.0,
    this.panelWidth = 260.0,
    this.margin = 12.0,
    this.fontSize = 11.0,
    this.fontFamily = 'monospace',
    this.snapToEdge = true,
    this.snapDuration = const Duration(milliseconds: 320),
    this.snapCurve = Curves.easeOutCubic,
    this.showInReleaseMode = false,
  })  : assert(
          opacity > 0 && opacity <= 1,
          'OmniDebugOverlayConfig.opacity must be in (0, 1].',
        ),
        assert(
          bubbleSize > 0,
          'OmniDebugOverlayConfig.bubbleSize must be positive.',
        ),
        assert(
          panelWidth > 0,
          'OmniDebugOverlayConfig.panelWidth must be positive.',
        ),
        assert(
          margin >= 0,
          'OmniDebugOverlayConfig.margin must not be negative.',
        ),
        assert(
          fontSize > 0,
          'OmniDebugOverlayConfig.fontSize must be positive.',
        );

  /// The default configuration: a dark `omni` bubble in the bottom-right
  /// corner that snaps to the nearest edge and hides in release builds.
  static const OmniDebugOverlayConfig defaults = OmniDebugOverlayConfig();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OmniDebugOverlayConfig &&
        other.initialCorner == initialCorner &&
        other.label == label &&
        other.bubbleColor == bubbleColor &&
        other.panelColor == panelColor &&
        other.foregroundColor == foregroundColor &&
        other.accentColor == accentColor &&
        other.opacity == opacity &&
        other.bubbleSize == bubbleSize &&
        other.panelWidth == panelWidth &&
        other.margin == margin &&
        other.fontSize == fontSize &&
        other.fontFamily == fontFamily &&
        other.snapToEdge == snapToEdge &&
        other.snapDuration == snapDuration &&
        other.snapCurve == snapCurve &&
        other.showInReleaseMode == showInReleaseMode;
  }

  @override
  int get hashCode => Object.hash(
        initialCorner,
        label,
        bubbleColor,
        panelColor,
        foregroundColor,
        accentColor,
        opacity,
        bubbleSize,
        panelWidth,
        margin,
        fontSize,
        fontFamily,
        snapToEdge,
        snapDuration,
        snapCurve,
        showInReleaseMode,
      );

  @override
  String toString() => 'OmniDebugOverlayConfig(corner: ${initialCorner.name}, '
      'label: $label, bubbleSize: $bubbleSize, panelWidth: $panelWidth, '
      'snapToEdge: $snapToEdge, showInReleaseMode: $showInReleaseMode)';
}
