import 'package:flutter/widgets.dart';

import 'omni_breakpoints.dart';
import 'omni_pixel_core.dart';

/// Selects one of four widgets by the device class of the current screen.
///
/// ```dart
/// OmniResponsiveBuilder(
///   mobile: MobileLayout(),   // required
///   tablet: TabletLayout(),   // optional
///   desktop: DesktopLayout(), // optional
///   watch: WatchLayout(),     // optional
/// )
/// ```
///
/// Classification uses the **screen width** (not the parent's constraints)
/// against [breakpoints]. Missing variants fall back toward [mobile]:
/// watch → mobile, tablet → mobile, desktop → tablet → mobile.
///
/// Breakpoint resolution order: [breakpoints] on this widget →
/// breakpoints configured globally on `OmniBuilder` / `OmniPixel` →
/// [OmniBreakpoints.defaults]. Works with or without OmniPixel
/// initialized.
class OmniResponsiveBuilder extends StatelessWidget {
  /// Shown for [OmniDeviceType.mobile] and as the final fallback for
  /// every missing variant.
  final Widget mobile;

  /// Shown for [OmniDeviceType.watch]. Falls back to [mobile].
  final Widget? watch;

  /// Shown for [OmniDeviceType.tablet]. Falls back to [mobile].
  final Widget? tablet;

  /// Shown for [OmniDeviceType.desktop]. Falls back to [tablet], then
  /// [mobile].
  final Widget? desktop;

  /// Per-widget breakpoint override. `null` uses the global
  /// configuration, then [OmniBreakpoints.defaults].
  final OmniBreakpoints? breakpoints;

  const OmniResponsiveBuilder({
    super.key,
    required this.mobile,
    this.watch,
    this.tablet,
    this.desktop,
    this.breakpoints,
  });

  @override
  Widget build(BuildContext context) {
    // Reading the size via MediaQuery subscribes this widget to size
    // changes, so rotation and window resizes re-select automatically.
    final width = OmniPixel.sizeOf(context).width;
    final resolved =
        breakpoints ?? OmniPixel.maybeBreakpoints ?? OmniBreakpoints.defaults;
    return switch (resolved.resolve(width)) {
      OmniDeviceType.watch => watch ?? mobile,
      OmniDeviceType.mobile => mobile,
      OmniDeviceType.tablet => tablet ?? mobile,
      OmniDeviceType.desktop => desktop ?? tablet ?? mobile,
    };
  }
}
