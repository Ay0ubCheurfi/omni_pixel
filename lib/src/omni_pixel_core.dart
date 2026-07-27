import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'omni_breakpoints.dart';
import 'omni_device.dart';
import 'omni_multiplier.dart';
import 'omni_platform.dart';
import 'omni_rebuild.dart';

/// Core engine of the omni_pixel package.
///
/// Holds the current screen metrics, the registered design devices (Figma
/// frames), the multiplier rules, and everything derived from them:
/// the selected design device, the `.opx` scale factor and the resolved
/// multiplier.
///
/// Normally you never touch this class directly — wrap your app in
/// `OmniBuilder` and use the `num` extensions (`48.opx`, `10.h`, ...).
/// Direct access is useful for debugging (`OmniPixel.instance.scale`) and
/// for tests (`OmniPixel.configure`).
class OmniPixel {
  OmniPixel._();

  static final OmniPixel _instance = OmniPixel._();

  /// The singleton instance.
  static OmniPixel get instance => _instance;

  /// Test hook: forces the platform used for design-device selection and
  /// multiplier matching. Set back to `null` to auto-detect again.
  static OmniPlatform? debugPlatformOverride;

  bool _ready = false;
  Size _size = Size.zero;
  List<OmniDevice> _devices = const [];
  List<OmniMultiplier> _multipliers = const [];
  OmniBreakpoints? _breakpoints;
  OmniDevice? _override;
  OmniDevice? _designDevice;
  OmniPlatform _platform = OmniPlatform.android; // replaced on configure
  double _scale = 1;
  double _multiplier = 1;

  // --------------------------------------------------------------------------
  // Initialization
  // --------------------------------------------------------------------------

  /// Initializes OmniPixel from a [BuildContext].
  ///
  /// Reads the screen size via `MediaQuery` (falling back to the raw
  /// [View] if no `MediaQuery` is available, e.g. above `MaterialApp`).
  ///
  /// Prefer wrapping your app with `OmniBuilder`, which calls this for you
  /// and re-runs it on orientation / window-size changes.
  static void init(
    BuildContext context, {
    required List<OmniDevice> devices,
    List<OmniMultiplier> multipliers = const [],
    OmniBreakpoints? breakpoints,
    OmniDevice? designDeviceOverride,
  }) {
    configure(
      size: sizeOf(context),
      devices: devices,
      multipliers: multipliers,
      breakpoints: breakpoints,
      designDeviceOverride: designDeviceOverride,
    );
  }

  /// Re-runs [init] with the previously supplied configuration and
  /// force-rebuilds the subtree below [context], so descendants that read
  /// `.opx` / `.h` / `.w` in their `build()` re-render with the new
  /// metrics. Call when the metrics may have changed (orientation, window
  /// resize). `OmniBuilder` does this automatically.
  static void update(BuildContext context) {
    _instance._checkReady();
    init(
      context,
      devices: _instance._devices,
      multipliers: _instance._multipliers,
      breakpoints: _instance._breakpoints,
      designDeviceOverride: _instance._override,
    );
    omniMarkSubtreeDirty(context);
  }

  /// Context-free configuration. This is what [init] delegates to, and the
  /// easiest way to drive OmniPixel in unit tests:
  ///
  /// ```dart
  /// OmniPixel.configure(
  ///   size: const Size(430, 932),
  ///   devices: const [OmniDevices.iphone13And14],
  /// );
  /// expect(48.opx, closeTo(48 * 932 / 844, 1e-9));
  /// ```
  static void configure({
    required Size size,
    required List<OmniDevice> devices,
    List<OmniMultiplier> multipliers = const [],
    OmniBreakpoints? breakpoints,
    OmniDevice? designDeviceOverride,
  }) {
    if (devices.isEmpty) {
      throw FlutterError(
        'OmniPixel was configured with an empty devices list.\n'
        'Provide at least one OmniDevice — the Figma frame your design '
        'uses — e.g. devices: const [OmniDevices.iphone13And14].',
      );
    }
    if (size.width <= 0 || size.height <= 0) {
      throw FlutterError(
        'OmniPixel received an invalid screen size: $size.\n'
        'Make sure OmniBuilder / OmniPixel.init runs below a laid-out '
        'MediaQuery (for example inside MaterialApp.builder).',
      );
    }

    final i = _instance
      .._size = size
      .._devices = List<OmniDevice>.unmodifiable(devices)
      .._multipliers = List<OmniMultiplier>.unmodifiable(multipliers)
      .._breakpoints = breakpoints
      .._override = designDeviceOverride
      .._platform = debugPlatformOverride ?? OmniPlatform.resolve();

    final design = designDeviceOverride ?? i._selectDesignDevice();
    i._designDevice = design;
    i._scale = i._rawLongest / design.longestSide;
    i._multiplier = i._resolveMultiplier();
    i._ready = true;
  }

  /// Returns OmniPixel to the uninitialized state. Intended for tests.
  static void reset() {
    _instance
      .._ready = false
      .._size = Size.zero
      .._devices = const []
      .._multipliers = const []
      .._breakpoints = null
      .._override = null
      .._designDevice = null
      .._scale = 1
      .._multiplier = 1;
  }

  /// Resolves the current logical screen size from [context].
  ///
  /// Prefers `MediaQuery.maybeSizeOf` — which also subscribes the calling
  /// widget to size changes — and falls back to the raw [View] when no
  /// `MediaQuery` is available (e.g. above `MaterialApp`).
  ///
  /// Works before OmniPixel is initialized; `OmniResponsiveBuilder` and
  /// `OmniOrientationBuilder` rely on that.
  static Size sizeOf(BuildContext context) {
    final fromQuery = MediaQuery.maybeSizeOf(context);
    if (fromQuery != null) return fromQuery;
    final view = View.of(context);
    return view.physicalSize / view.devicePixelRatio;
  }

  // --------------------------------------------------------------------------
  // Internal math (raw values, no readiness guard — used during configure)
  // --------------------------------------------------------------------------

  double get _rawLongest => math.max(_size.width, _size.height);
  double get _rawShortest => math.min(_size.width, _size.height);
  double get _rawRatio => _rawLongest / _rawShortest;

  /// Picks the best design device for the current screen.
  ///
  /// 1. Prefer devices whose [OmniDevice.platform] equals the current
  ///    platform. If none, fall back to platform-agnostic devices
  ///    (`platform == null`). If none of those either, consider all.
  /// 2. Within that pool, pick the device whose aspect ratio is closest to
  ///    the screen's aspect ratio.
  /// 3. Ties are broken by the closest longest side.
  OmniDevice _selectDesignDevice() {
    var pool = _devices.where((d) => d.platform == _platform).toList();
    if (pool.isEmpty) {
      pool = _devices.where((d) => d.platform == null).toList();
    }
    if (pool.isEmpty) pool = _devices;

    var best = pool.first;
    var bestRatioDiff = (best.aspectRatio - _rawRatio).abs();
    var bestSideDiff = (best.longestSide - _rawLongest).abs();

    for (final device in pool.skip(1)) {
      final ratioDiff = (device.aspectRatio - _rawRatio).abs();
      final sideDiff = (device.longestSide - _rawLongest).abs();
      final betterRatio = ratioDiff < bestRatioDiff - 1e-9;
      final sameRatio = (ratioDiff - bestRatioDiff).abs() <= 1e-9;
      if (betterRatio || (sameRatio && sideDiff < bestSideDiff)) {
        best = device;
        bestRatioDiff = ratioDiff;
        bestSideDiff = sideDiff;
      }
    }
    return best;
  }

  /// Resolves the active multiplier from the registered rules.
  /// Platform-specific rules win over platform-agnostic ones; within each
  /// group, the first matching rule (in list order) wins. Defaults to `1.0`.
  double _resolveMultiplier() {
    for (final rule in _multipliers) {
      if (rule.platform == _platform && rule.contains(_rawRatio)) {
        return rule.multiplier;
      }
    }
    for (final rule in _multipliers) {
      if (rule.platform == null && rule.contains(_rawRatio)) {
        return rule.multiplier;
      }
    }
    return 1.0;
  }

  void _checkReady() {
    if (!_ready) {
      throw FlutterError(
        'OmniPixel was used before it was initialized.\n'
        'Wrap your app with OmniBuilder — usually inside MaterialApp.builder '
        '— or call OmniPixel.init(context, devices: [...]) before using '
        '.opx / .h / .w / .dh / .dw.',
      );
    }
  }

  // --------------------------------------------------------------------------
  // Public state
  // --------------------------------------------------------------------------

  /// Current screen width in logical pixels.
  double get width {
    _checkReady();
    return _size.width;
  }

  /// Current screen height in logical pixels.
  double get height {
    _checkReady();
    return _size.height;
  }

  /// The longer of [width] and [height]. `.opx` scales along this axis.
  double get longestSide {
    _checkReady();
    return _rawLongest;
  }

  /// The shorter of [width] and [height].
  double get shortestSide {
    _checkReady();
    return _rawShortest;
  }

  /// Orientation-independent aspect ratio: `longestSide / shortestSide`.
  /// Always `>= 1`, in portrait and landscape alike.
  double get aspectRatio {
    _checkReady();
    return _rawRatio;
  }

  /// Whether the screen is currently taller than it is wide.
  bool get isPortrait {
    _checkReady();
    return _size.height >= _size.width;
  }

  /// The platform used for device selection and multiplier matching.
  OmniPlatform get platform {
    _checkReady();
    return _platform;
  }

  /// The design device (Figma frame) currently in effect.
  OmniDevice get designDevice {
    _checkReady();
    return _designDevice!;
  }

  /// `screen.longestSide / designDevice.longestSide`. A value of `1.0`
  /// means the screen matches the design frame exactly.
  double get scale {
    _checkReady();
    return _scale;
  }

  /// The multiplier resolved from the registered [OmniMultiplier] rules
  /// (or `1.0` if none matched).
  double get multiplier {
    _checkReady();
    return _multiplier;
  }

  /// The globally configured [OmniBreakpoints], or `null` when none were
  /// set. Unlike [breakpoints] this never throws, so widgets that also
  /// work without initialization (`OmniResponsiveBuilder`) can read it
  /// safely.
  static OmniBreakpoints? get maybeBreakpoints => _instance._breakpoints;

  /// Whether OmniPixel has been initialized. Unlike the instance getters
  /// this never throws, so debug tooling (`OmniDebugOverlay`) can render a
  /// "not configured yet" state instead of blowing up.
  static bool get isInitialized => _instance._ready;

  /// The effective breakpoints: the configured ones, or
  /// [OmniBreakpoints.defaults].
  OmniBreakpoints get breakpoints {
    _checkReady();
    return _breakpoints ?? OmniBreakpoints.defaults;
  }

  /// The device class of the current screen, classified by **width**
  /// against [breakpoints].
  ///
  /// Width-based classification means rotating a phone to landscape can
  /// promote it to [OmniDeviceType.tablet]. That is intentional:
  /// responsive layout follows the available horizontal space, unlike
  /// `.opx`, which stays orientation-independent.
  OmniDeviceType get deviceType {
    _checkReady();
    return (_breakpoints ?? OmniBreakpoints.defaults).resolve(_size.width);
  }

  /// Whether [deviceType] is [OmniDeviceType.watch].
  bool get isWatch => deviceType == OmniDeviceType.watch;

  /// Whether [deviceType] is [OmniDeviceType.mobile].
  bool get isMobile => deviceType == OmniDeviceType.mobile;

  /// Whether [deviceType] is [OmniDeviceType.tablet].
  bool get isTablet => deviceType == OmniDeviceType.tablet;

  /// Whether [deviceType] is [OmniDeviceType.desktop].
  bool get isDesktop => deviceType == OmniDeviceType.desktop;

  // --------------------------------------------------------------------------
  // Sizing
  // --------------------------------------------------------------------------

  /// Omni pixels: `value * scale * multiplier`.
  /// `48.opx` renders a 48 px Figma element pixel-perfectly on any screen.
  double opx(num value) {
    _checkReady();
    return value.toDouble() * _scale * _multiplier;
  }

  /// Multiplier-aware percentage of the screen height.
  double h(num value) {
    _checkReady();
    return value.toDouble() * _size.height / 100 * _multiplier;
  }

  /// Multiplier-aware percentage of the screen width.
  double w(num value) {
    _checkReady();
    return value.toDouble() * _size.width / 100 * _multiplier;
  }

  /// Raw percentage of the screen height (no multiplier).
  double dh(num value) {
    _checkReady();
    return value.toDouble() * _size.height / 100;
  }

  /// Raw percentage of the screen width (no multiplier).
  double dw(num value) {
    _checkReady();
    return value.toDouble() * _size.width / 100;
  }

  /// Raw percentage of the longest side (orientation-independent).
  double ls(num value) {
    _checkReady();
    return value.toDouble() * _rawLongest / 100;
  }

  /// Raw percentage of the shortest side (orientation-independent).
  double ss(num value) {
    _checkReady();
    return value.toDouble() * _rawShortest / 100;
  }

  /// One-line summary of the current state — handy for debug overlays.
  String debugDescription() {
    _checkReady();
    return 'OmniPixel(size: ${_size.width.toStringAsFixed(1)}x'
        '${_size.height.toStringAsFixed(1)}, '
        'platform: ${_platform.name}, '
        'device: ${deviceType.name}, '
        'design: ${_designDevice!.name}, '
        'scale: ${_scale.toStringAsFixed(4)}, '
        'multiplier: ${_multiplier.toStringAsFixed(2)}, '
        'ratio: ${_rawRatio.toStringAsFixed(3)})';
  }
}

// ----------------------------------------------------------------------------
// Global getters (parity with the original ResponsiveSizer snippet)
// ----------------------------------------------------------------------------

/// Current screen height in logical pixels.
double get deviceHeight => OmniPixel.instance.height;

/// Current screen width in logical pixels.
double get deviceWidth => OmniPixel.instance.width;

/// Orientation-independent aspect ratio (`longestSide / shortestSide`).
double get deviceAspectRatio => OmniPixel.instance.aspectRatio;
