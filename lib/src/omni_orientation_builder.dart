import 'package:flutter/widgets.dart';

import 'omni_pixel_core.dart';

/// Builds one of two subtrees depending on the **screen** orientation.
///
/// ```dart
/// OmniOrientationBuilder(
///   portrait: (context) => PortraitLayout(),
///   landscape: (context) => LandscapeLayout(),
/// )
/// ```
///
/// Unlike Flutter's [OrientationBuilder], which derives orientation from
/// the parent's *constraints*, this widget uses the screen (`MediaQuery`)
/// orientation, so it always agrees with `OmniPixel.instance.isPortrait`
/// even inside a constrained parent. An exactly square screen counts as
/// portrait. Does not require OmniPixel to be initialized.
class OmniOrientationBuilder extends StatelessWidget {
  /// Built when the screen is at least as tall as it is wide.
  final WidgetBuilder portrait;

  /// Built when the screen is wider than it is tall.
  final WidgetBuilder landscape;

  const OmniOrientationBuilder({
    super.key,
    required this.portrait,
    required this.landscape,
  });

  @override
  Widget build(BuildContext context) {
    // maybeOrientationOf subscribes only to orientation flips (not every
    // size change); the fallback covers trees without a MediaQuery.
    final orientation = MediaQuery.maybeOrientationOf(context) ??
        _fromSize(OmniPixel.sizeOf(context));
    return orientation == Orientation.portrait
        ? portrait(context)
        : landscape(context);
  }

  static Orientation _fromSize(Size size) =>
      size.width > size.height ? Orientation.landscape : Orientation.portrait;
}
