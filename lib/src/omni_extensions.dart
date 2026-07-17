import 'omni_pixel_core.dart';

/// Responsive sizing extensions on [num].
///
/// Requires OmniPixel to be initialized first (wrap your app in
/// `OmniBuilder`, or call `OmniPixel.init` / `OmniPixel.configure`).
///
/// If another package in the same file also defines `.h` / `.w`, resolve
/// the conflict with an import combinator:
///
/// ```dart
/// import 'package:omni_pixel/omni_pixel.dart' hide OmniPixelNum;
/// // ...or hide the other package's extension instead.
/// ```
extension OmniPixelNum on num {
  /// **Omni pixel** — the headline feature.
  ///
  /// Takes the value straight from Figma and scales it by
  /// `screen.longestSide / designDevice.longestSide`, then by the
  /// multiplier resolved from your [OmniMultiplier] rules.
  ///
  /// A 48 px button in a 390x844 Figma frame:
  /// ```dart
  /// SizedBox(height: 48.opx) // 48.0 on an iPhone 14, ~53.0 on a Pro Max
  /// ```
  double get opx => OmniPixel.instance.opx(this);

  /// Percentage of the screen **height**, multiplier-aware.
  ///
  /// ```dart
  /// SizedBox(height: 23.h) // 23% of screen height x multiplier
  /// ```
  double get h => OmniPixel.instance.h(this);

  /// Percentage of the screen **width**, multiplier-aware.
  ///
  /// ```dart
  /// SizedBox(width: 50.w) // 50% of screen width x multiplier
  /// ```
  double get w => OmniPixel.instance.w(this);

  /// Raw percentage of the screen **height** (no multiplier).
  ///
  /// ```dart
  /// SizedBox(height: 23.dh)
  /// ```
  double get dh => OmniPixel.instance.dh(this);

  /// Raw percentage of the screen **width** (no multiplier).
  ///
  /// ```dart
  /// SizedBox(width: 23.dw)
  /// ```
  double get dw => OmniPixel.instance.dw(this);

  /// Raw percentage of the **longest side** — stable across orientation
  /// changes, in the same spirit as `.opx`.
  double get ls => OmniPixel.instance.ls(this);

  /// Raw percentage of the **shortest side** — stable across orientation
  /// changes.
  double get ss => OmniPixel.instance.ss(this);
}
