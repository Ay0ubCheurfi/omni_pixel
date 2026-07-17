import 'package:flutter/widgets.dart';

import 'omni_breakpoints.dart';
import 'omni_device.dart';
import 'omni_multiplier.dart';
import 'omni_pixel_core.dart';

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
/// orientation or window-size change — it re-runs `OmniPixel.init`, so
/// `.opx`, `.h`, `.w`, `.dh` and `.dw` always reflect the current metrics.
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
        // this build also subscribes us to size changes, so keyboard-safe
        // resizes, split-screen and desktop window drags all propagate.
        OmniPixel.init(
          context,
          devices: devices,
          multipliers: multipliers,
          breakpoints: breakpoints,
          designDeviceOverride: designDeviceOverride,
        );

        final b = builder;
        if (b != null) {
          return b(context, orientation, OmniPixel.instance.designDevice);
        }
        return child!;
      },
    );
  }
}
