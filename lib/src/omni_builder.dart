import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'omni_breakpoints.dart';
import 'omni_debug_overlay.dart';
import 'omni_debug_overlay_config.dart';
import 'omni_device.dart';
import 'omni_multiplier.dart';
import 'omni_pixel_core.dart';
import 'omni_rebuild.dart';

/// Signature for [OmniBuilder.builder]. Also hands you the design device
/// OmniPixel selected, in case you want to branch layouts on it.
typedef OmniWidgetBuilder = Widget Function(
  BuildContext context,
  Orientation orientation,
  OmniDevice designDevice,
);

/// Initializes OmniPixel and keeps it in sync with the screen.
///
/// Give it the Figma device frames your designers used ([devices]) and,
/// optionally, your [multipliers]. On every build — and on every
/// orientation or window-size change — it re-runs `OmniPixel.init` and
/// then force-rebuilds the subtree, so `.opx`, `.h`, `.w`, `.dh` and
/// `.dw` read anywhere inside a descendant's `build()` re-render with
/// the new metrics. Without that forced rebuild only widgets that
/// subscribe to `MediaQuery` themselves (like `OmniResponsiveBuilder`)
/// would update; plain `.opx` usage would stay frozen until something
/// else happened to rebuild it.
///
/// The recommended place is `MaterialApp.builder`, so every route is
/// covered:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => OmniBuilder(
///     devices: const [OmniDevices.iphone13And14, OmniDevices.androidCompact],
///     multipliers: const [
///       OmniMultiplier.above(2.16, 1.03, platform: OmniPlatform.android),
///       OmniMultiplier.below(1.6, 0.95), // tablets / squarish screens
///     ],
///     child: child!,
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// Use [builder] instead of [child] when you also want the current
/// [Orientation] and the selected design device.
class OmniBuilder extends StatelessWidget {
  /// The Figma frames used in the design. OmniPixel picks the best match
  /// for the current screen (platform first, then closest aspect ratio,
  /// then closest longest side). Must not be empty.
  final List<OmniDevice> devices;

  /// Aspect-ratio + platform multiplier rules. See [OmniMultiplier].
  final List<OmniMultiplier> multipliers;

  /// Global device-type breakpoints, used by `OmniResponsiveBuilder` and
  /// `OmniPixel.deviceType` whenever no per-widget override is given.
  /// `null` means [OmniBreakpoints.defaults].
  final OmniBreakpoints? breakpoints;

  /// Skips automatic selection and forces this design device.
  final OmniDevice? designDeviceOverride;

  /// Floats an [OmniDebugOverlay] on top of the subtree: a draggable
  /// bubble that expands into a live readout of everything OmniPixel
  /// resolved for this screen.
  ///
  /// Hidden in release builds unless
  /// [OmniDebugOverlayConfig.showInReleaseMode] says otherwise. Profile
  /// builds always show it.
  ///
  /// Treat this as a compile-time constant. Flipping it at runtime inserts
  /// or removes a [Stack] above [child], which re-parents the whole
  /// subtree — a `Navigator` below it would be rebuilt from scratch and
  /// lose its route stack.
  final bool debugOverlay;

  /// Appearance and behavior of the overlay enabled by [debugOverlay].
  /// `null` means [OmniDebugOverlayConfig.defaults].
  final OmniDebugOverlayConfig? debugOverlayConfig;

  /// The subtree to size. Provide this or [builder].
  final Widget? child;

  /// Builder variant of [child], invoked after OmniPixel is initialized.
  final OmniWidgetBuilder? builder;

  const OmniBuilder({
    super.key,
    required this.devices,
    this.multipliers = const [],
    this.breakpoints,
    this.designDeviceOverride,
    this.debugOverlay = false,
    this.debugOverlayConfig,
    this.child,
    this.builder,
  }) : assert(
          child != null || builder != null,
          'OmniBuilder needs a child or a builder.',
        );

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        // Re-initialize with the current metrics. Reading MediaQuery inside
        // this build subscribes this element to size changes, so the
        // callback re-runs on every resize / rotation — but that alone only
        // refreshes the singleton. Returning the same `child` instance lets
        // Element.updateChild skip the subtree entirely, so widgets that
        // baked `.opx` values into their build output would never re-render.
        // The explicit dirty walk below is what pushes the new metrics into
        // already-mounted descendants.
        OmniPixel.init(
          context,
          devices: devices,
          multipliers: multipliers,
          breakpoints: breakpoints,
          designDeviceOverride: designDeviceOverride,
        );
        omniMarkSubtreeDirty(context);

        final b = builder;
        final content = b != null
            ? b(context, orientation, OmniPixel.instance.designDevice)
            : child!;

        final config = debugOverlayConfig ?? OmniDebugOverlayConfig.defaults;
        if (!debugOverlay || (kReleaseMode && !config.showInReleaseMode)) {
          return content;
        }
        // StackFit.passthrough hands `content` byte-identical constraints
        // and sizes the stack to it, so the app's layout is unchanged —
        // both inside MaterialApp.builder (tight constraints) and under
        // unbounded ones, where StackFit.expand would assert.
        //
        // Alignment.topLeft is non-directional, so no Directionality is
        // required above: OmniBuilder is also documented to work wrapping
        // MaterialApp, where there is none.
        //
        // No IgnorePointer: RenderStack has no hitTestSelf, so taps that
        // miss the bubble fall straight through to the app.
        return Stack(
          fit: StackFit.passthrough,
          alignment: Alignment.topLeft,
          children: [
            content,
            Positioned.fill(child: OmniDebugOverlay(config: config)),
          ],
        );
      },
    );
  }
}
