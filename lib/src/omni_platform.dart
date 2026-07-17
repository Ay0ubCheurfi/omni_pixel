import 'package:flutter/foundation.dart';

/// The platforms OmniPixel can target when selecting a design device and
/// matching multiplier rules.
///
/// Detection is web-safe: it uses [kIsWeb] and [defaultTargetPlatform]
/// instead of `dart:io`, so the package works on every Flutter target.
enum OmniPlatform {
  android,
  ios,
  macos,
  windows,
  linux,
  fuchsia,
  web;

  /// Resolves the platform the app is currently running on.
  ///
  /// Web is checked first, so a Flutter web app opened on an iPhone
  /// resolves to [OmniPlatform.web], not [OmniPlatform.ios].
  static OmniPlatform resolve() {
    if (kIsWeb) return OmniPlatform.web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return OmniPlatform.android;
      case TargetPlatform.iOS:
        return OmniPlatform.ios;
      case TargetPlatform.macOS:
        return OmniPlatform.macos;
      case TargetPlatform.windows:
        return OmniPlatform.windows;
      case TargetPlatform.linux:
        return OmniPlatform.linux;
      case TargetPlatform.fuchsia:
        return OmniPlatform.fuchsia;
    }
  }
}
