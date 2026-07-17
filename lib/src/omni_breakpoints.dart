/// The device classes omni_pixel distinguishes, ordered smallest to
/// largest (so `index` ascends with typical screen width).
///
/// Classification is **width-based** — see [OmniBreakpoints.resolve].
enum OmniDeviceType {
  /// Screens narrower than [OmniBreakpoints.maxWatch].
  watch,

  /// Screens from [OmniBreakpoints.maxWatch] up to (excluding)
  /// [OmniBreakpoints.maxMobile].
  mobile,

  /// Screens from [OmniBreakpoints.maxMobile] up to (excluding)
  /// [OmniBreakpoints.maxTablet].
  tablet,

  /// Screens at or above [OmniBreakpoints.maxTablet].
  desktop,
}

/// Width thresholds that map a screen width to an [OmniDeviceType].
///
/// Bounds are **min-inclusive, max-exclusive**, the same convention as
/// `OmniMultiplier`: a width of exactly [maxMobile] is a tablet, not a
/// mobile, so adjacent classes can never both match.
///
/// | width              | class   |
/// | ------------------ | ------- |
/// | `< maxWatch` (300) | watch   |
/// | `< maxMobile` (600)| mobile  |
/// | `< maxTablet` (1024)| tablet |
/// | `>= maxTablet`     | desktop |
///
/// Pass custom thresholds per widget (`OmniResponsiveBuilder(breakpoints:)`)
/// or globally (`OmniBuilder(breakpoints:)`):
///
/// ```dart
/// const OmniBreakpoints(maxWatch: 250, maxMobile: 700, maxTablet: 1200)
/// ```
class OmniBreakpoints {
  /// Exclusive upper bound of the watch class. Defaults to `300`.
  final double maxWatch;

  /// Exclusive upper bound of the mobile class. Defaults to `600`.
  final double maxMobile;

  /// Exclusive upper bound of the tablet class. Defaults to `1024`.
  final double maxTablet;

  const OmniBreakpoints({
    this.maxWatch = 300,
    this.maxMobile = 600,
    this.maxTablet = 1024,
  })  : assert(maxWatch > 0, 'maxWatch must be > 0'),
        assert(maxWatch < maxMobile, 'maxWatch must be < maxMobile'),
        assert(maxMobile < maxTablet, 'maxMobile must be < maxTablet');

  /// The package defaults: watch < 300 <= mobile < 600 <= tablet < 1024
  /// <= desktop.
  static const defaults = OmniBreakpoints();

  /// Classifies a logical-pixel [width] (min-inclusive / max-exclusive).
  OmniDeviceType resolve(double width) {
    if (width < maxWatch) return OmniDeviceType.watch;
    if (width < maxMobile) return OmniDeviceType.mobile;
    if (width < maxTablet) return OmniDeviceType.tablet;
    return OmniDeviceType.desktop;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OmniBreakpoints &&
          other.maxWatch == maxWatch &&
          other.maxMobile == maxMobile &&
          other.maxTablet == maxTablet;

  @override
  int get hashCode => Object.hash(maxWatch, maxMobile, maxTablet);

  @override
  String toString() =>
      'OmniBreakpoints(watch < $maxWatch <= mobile < $maxMobile '
      '<= tablet < $maxTablet <= desktop)';
}
