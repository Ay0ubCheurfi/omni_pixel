import 'dart:math' as math;

import 'omni_platform.dart';

/// A design frame — typically the Figma frame your designers work on.
///
/// `width` and `height` are the logical-pixel dimensions of the frame
/// (e.g. `390 x 844` for an iPhone 14 frame in Figma).
///
/// [platform] is optional. When set, OmniPixel prefers this device while
/// running on that platform (see the selection rules in `OmniPixel`).
/// Leave it `null` for a universal frame.
class OmniDevice {
  /// Human-readable name, e.g. `'iPhone 14'`. Used in debug output.
  final String name;

  /// Frame width in logical pixels.
  final double width;

  /// Frame height in logical pixels.
  final double height;

  /// Optional platform this frame targets. `null` means "any platform".
  final OmniPlatform? platform;

  const OmniDevice({
    required this.name,
    required this.width,
    required this.height,
    this.platform,
  })  : assert(width > 0, 'width must be > 0'),
        assert(height > 0, 'height must be > 0');

  /// The longest side of the frame. `.opx` scaling is based on this.
  double get longestSide => math.max(width, height);

  /// The shortest side of the frame.
  double get shortestSide => math.min(width, height);

  /// Orientation-independent aspect ratio: `longestSide / shortestSide`.
  /// Always `>= 1`, so a frame matches the same ratio range in portrait
  /// and landscape.
  double get aspectRatio => longestSide / shortestSide;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OmniDevice &&
          other.name == name &&
          other.width == width &&
          other.height == height &&
          other.platform == platform;

  @override
  int get hashCode => Object.hash(name, width, height, platform);

  @override
  String toString() =>
      'OmniDevice($name, ${width}x$height'
      '${platform == null ? '' : ', ${platform!.name}'})';
}

/// Presets matching the default frame sizes Figma offers.
///
/// These are just a convenience — any custom [OmniDevice] works. If your
/// designer uses a frame that isn't listed here, create your own:
///
/// ```dart
/// const designFrame = OmniDevice(name: 'Our frame', width: 375, height: 812);
/// ```
abstract final class OmniDevices {
  // Phone
  static const iphone17 = OmniDevice(
      name: 'iPhone 17', width: 402, height: 874, platform: OmniPlatform.ios);
  static const iphone16And17Pro = OmniDevice(
      name: 'iPhone 16 & 17 Pro',
      width: 402,
      height: 874,
      platform: OmniPlatform.ios);
  static const iphone16 = OmniDevice(
      name: 'iPhone 16', width: 393, height: 852, platform: OmniPlatform.ios);
  static const iphone16And17ProMax = OmniDevice(
      name: 'iPhone 16 & 17 Pro Max',
      width: 440,
      height: 956,
      platform: OmniPlatform.ios);
  static const iphone16Plus = OmniDevice(
      name: 'iPhone 16 Plus',
      width: 430,
      height: 932,
      platform: OmniPlatform.ios);
  static const iphoneAir = OmniDevice(
      name: 'iPhone Air', width: 420, height: 912, platform: OmniPlatform.ios);
  static const iphone14And15ProMax = OmniDevice(
      name: 'iPhone 14 & 15 Pro Max',
      width: 430,
      height: 932,
      platform: OmniPlatform.ios);
  static const iphone14And15Pro = OmniDevice(
      name: 'iPhone 14 & 15 Pro',
      width: 393,
      height: 852,
      platform: OmniPlatform.ios);
  static const iphone13And14 = OmniDevice(
      name: 'iPhone 13 & 14',
      width: 390,
      height: 844,
      platform: OmniPlatform.ios);
  static const iphone14Plus = OmniDevice(
      name: 'iPhone 14 Plus',
      width: 428,
      height: 926,
      platform: OmniPlatform.ios);
  static const androidCompact = OmniDevice(
      name: 'Android Compact',
      width: 412,
      height: 917,
      platform: OmniPlatform.android);
  static const androidMedium = OmniDevice(
      name: 'Android Medium',
      width: 700,
      height: 840,
      platform: OmniPlatform.android);

  // Tablet
  static const ipadMini = OmniDevice(
      name: 'iPad mini 8.3',
      width: 744,
      height: 1133,
      platform: OmniPlatform.ios);
  static const surfacePro8 = OmniDevice(
      name: 'Surface Pro 8',
      width: 1440,
      height: 960,
      platform: OmniPlatform.windows);
  static const ipadPro11 = OmniDevice(
      name: 'iPad Pro 11"',
      width: 834,
      height: 1194,
      platform: OmniPlatform.ios);
  static const ipadPro129 = OmniDevice(
      name: 'iPad Pro 12.9"',
      width: 1024,
      height: 1366,
      platform: OmniPlatform.ios);
  static const androidExpanded = OmniDevice(
      name: 'Android Expanded',
      width: 1280,
      height: 800,
      platform: OmniPlatform.android);

  // Desktop
  static const macbookAir = OmniDevice(
      name: 'MacBook Air',
      width: 1280,
      height: 832,
      platform: OmniPlatform.macos);
  static const macbookPro14 = OmniDevice(
      name: 'MacBook Pro 14"',
      width: 1512,
      height: 982,
      platform: OmniPlatform.macos);
  static const macbookPro16 = OmniDevice(
      name: 'MacBook Pro 16"',
      width: 1728,
      height: 1117,
      platform: OmniPlatform.macos);
  static const desktop = OmniDevice(name: 'Desktop', width: 1440, height: 1024);
  static const wireframes =
      OmniDevice(name: 'Wireframes', width: 1440, height: 1024);
  static const tv = OmniDevice(name: 'TV', width: 1280, height: 720);

  // Watch — Flutter has no watchOS target, so these frames stay universal.
  static const appleWatch42mmSeries10 =
      OmniDevice(name: 'Apple Watch Series 10 42mm', width: 187, height: 223);
  static const appleWatch46mmSeries10 =
      OmniDevice(name: 'Apple Watch Series 10 46mm', width: 208, height: 248);
  static const appleWatch41mm =
      OmniDevice(name: 'Apple Watch 41mm', width: 176, height: 215);
  static const appleWatch45mm =
      OmniDevice(name: 'Apple Watch 45mm', width: 198, height: 242);
  static const appleWatch44mm =
      OmniDevice(name: 'Apple Watch 44mm', width: 184, height: 224);
  static const appleWatch40mm =
      OmniDevice(name: 'Apple Watch 40mm', width: 162, height: 197);

  // Legacy — older Figma presets.
  static const iphone13Mini = OmniDevice(
      name: 'iPhone 13 mini',
      width: 375,
      height: 812,
      platform: OmniPlatform.ios);
  static const iphoneSE = OmniDevice(
      name: 'iPhone SE', width: 320, height: 568, platform: OmniPlatform.ios);
  static const iphone13ProMax = OmniDevice(
      name: 'iPhone 13 Pro Max',
      width: 428,
      height: 926,
      platform: OmniPlatform.ios);
  static const iphone13And13Pro = OmniDevice(
      name: 'iPhone 13 / 13 Pro',
      width: 390,
      height: 844,
      platform: OmniPlatform.ios);
  static const iphone11ProMax = OmniDevice(
      name: 'iPhone 11 Pro Max',
      width: 414,
      height: 896,
      platform: OmniPlatform.ios);
  static const iphone11ProAndX = OmniDevice(
      name: 'iPhone 11 Pro / X',
      width: 375,
      height: 812,
      platform: OmniPlatform.ios);
  static const iphone8Plus = OmniDevice(
      name: 'iPhone 8 Plus',
      width: 414,
      height: 736,
      platform: OmniPlatform.ios);
  static const iphone8 = OmniDevice(
      name: 'iPhone 8', width: 375, height: 667, platform: OmniPlatform.ios);
  static const androidSmall = OmniDevice(
      name: 'Android Small',
      width: 360,
      height: 640,
      platform: OmniPlatform.android);
  static const androidLarge = OmniDevice(
      name: 'Android Large',
      width: 360,
      height: 800,
      platform: OmniPlatform.android);
  static const pixel2 = OmniDevice(
      name: 'Google Pixel 2',
      width: 411,
      height: 731,
      platform: OmniPlatform.android);
  static const pixel2XL = OmniDevice(
      name: 'Google Pixel 2 XL',
      width: 411,
      height: 823,
      platform: OmniPlatform.android);
  static const ipadMini5 = OmniDevice(
      name: 'iPad mini 5',
      width: 768,
      height: 1024,
      platform: OmniPlatform.ios);
  static const surfacePro4 = OmniDevice(
      name: 'Surface Pro 4',
      width: 1368,
      height: 912,
      platform: OmniPlatform.windows);
  static const macbook = OmniDevice(
      name: 'MacBook', width: 1152, height: 700, platform: OmniPlatform.macos);
  static const macbookPro = OmniDevice(
      name: 'MacBook Pro',
      width: 1440,
      height: 900,
      platform: OmniPlatform.macos);
  static const surfaceBook = OmniDevice(
      name: 'Surface Book',
      width: 1500,
      height: 1000,
      platform: OmniPlatform.windows);
  static const appleWatch42mm =
      OmniDevice(name: 'Apple Watch 42mm', width: 156, height: 195);
  static const appleWatch38mm =
      OmniDevice(name: 'Apple Watch 38mm', width: 136, height: 170);
  static const imac = OmniDevice(
      name: 'iMac', width: 1280, height: 720, platform: OmniPlatform.macos);
  static const macintosh128k = OmniDevice(
      name: 'Macintosh 128k',
      width: 512,
      height: 342,
      platform: OmniPlatform.macos);
}
