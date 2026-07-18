import 'package:flutter/widgets.dart';

/// Marks every element below [context] as needing to build.
///
/// `.opx` / `.h` / `.w` are context-free reads of the `OmniPixel`
/// singleton, so widgets using them never subscribe to `MediaQuery` and
/// are not rebuilt when the metrics change. Worse, when `OmniBuilder`
/// returns the same `child` instance after a resize, `Element.updateChild`
/// short-circuits on the identical reference and skips the whole subtree.
/// Walking the descendants with [Element.markNeedsBuild] un-freezes that
/// slot and re-runs every `build()`, so stale `.opx` values are re-read.
///
/// Safe both mid-build (Flutter allows marking descendants of the element
/// currently building) and outside a build phase (e.g. from a
/// `WidgetsBindingObserver.didChangeMetrics` override). Uses
/// [Element.visitChildren] directly because the public
/// `visitChildElements` wrapper asserts when called during build.
///
/// Not exported from the package barrel — internal to omni_pixel.
void omniMarkSubtreeDirty(BuildContext context) {
  void markDirty(Element element) {
    element.visitChildren(markDirty);
    element.markNeedsBuild();
  }

  (context as Element).visitChildren(markDirty);
}
