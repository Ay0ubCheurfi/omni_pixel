import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_pixel/omni_pixel.dart';

void main() {
  setUp(() {
    OmniPixel.reset();
    OmniPixel.debugPlatformOverride = null;
  });

  tearDown(() {
    OmniPixel.reset();
    OmniPixel.debugPlatformOverride = null;
  });

  group('opx scaling', () {
    test('is identity when the screen matches the design frame', () {
      OmniPixel.configure(
        size: const Size(390, 844),
        devices: const [OmniDevices.iphone13And14],
      );
      expect(48.opx, 48.0);
      expect(OmniPixel.instance.scale, 1.0);
    });

    test('scales by the longest-side ratio on a bigger screen', () {
      OmniPixel.configure(
        size: const Size(430, 932), // iPhone 14 Pro Max
        devices: const [OmniDevices.iphone13And14], // longest side 844
      );
      expect(48.opx, closeTo(48 * 932 / 844, 1e-9));
    });

    test('uses the longest side in landscape too', () {
      OmniPixel.configure(
        size: const Size(844, 390), // same phone, rotated
        devices: const [OmniDevices.iphone13And14],
      );
      expect(OmniPixel.instance.scale, 1.0);
      expect(48.opx, 48.0);
      expect(OmniPixel.instance.aspectRatio, closeTo(844 / 390, 1e-9));
      expect(OmniPixel.instance.isPortrait, isFalse);
    });
  });

  group('multiplier rules', () {
    const rules = [
      OmniMultiplier.above(2.1, 0.9, platform: OmniPlatform.android),
      OmniMultiplier.above(2.1, 1.2), // any platform
    ];

    test('platform-specific rule wins over the generic one', () {
      OmniPixel.debugPlatformOverride = OmniPlatform.android;
      OmniPixel.configure(
        size: const Size(412, 917), // ratio ~2.226
        devices: const [OmniDevices.androidCompact],
        multipliers: rules,
      );
      expect(OmniPixel.instance.multiplier, 0.9);
      expect(48.opx, closeTo(48 * (917 / 917) * 0.9, 1e-9));
    });

    test('generic rule applies on other platforms', () {
      OmniPixel.debugPlatformOverride = OmniPlatform.ios;
      OmniPixel.configure(
        size: const Size(412, 917),
        devices: const [OmniDevices.androidCompact],
        multipliers: rules,
      );
      expect(OmniPixel.instance.multiplier, 1.2);
    });

    test('defaults to 1.0 when no rule matches', () {
      OmniPixel.configure(
        size: const Size(360, 640), // ratio ~1.78
        devices: const [OmniDevices.androidSmall],
        multipliers: rules,
      );
      expect(OmniPixel.instance.multiplier, 1.0);
    });

    test('ranges are min-inclusive and max-exclusive', () {
      const rule = OmniMultiplier.between(1.78, 2.04, 1.5);
      expect(rule.contains(1.78), isTrue);
      expect(rule.contains(2.039999), isTrue);
      expect(rule.contains(2.04), isFalse);
      expect(rule.contains(1.779999), isFalse);
    });

    test('applies to .h and .w but not .dh and .dw', () {
      OmniPixel.configure(
        size: const Size(400, 800), // ratio 2.0
        devices: const [OmniDevices.iphone13And14],
        multipliers: const [OmniMultiplier.between(1.9, 2.1, 1.1)],
      );
      expect(10.h, closeTo(10 * 800 / 100 * 1.1, 1e-9)); // 88
      expect(10.w, closeTo(10 * 400 / 100 * 1.1, 1e-9)); // 44
      expect(10.dh, closeTo(80, 1e-9));
      expect(10.dw, closeTo(40, 1e-9));
      expect(10.ls, closeTo(80, 1e-9));
      expect(10.ss, closeTo(40, 1e-9));
    });
  });

  group('design-device selection', () {
    const devices = [
      OmniDevices.iphone13And14, // ios, ratio ~2.164
      OmniDevices.androidCompact, // android, ratio ~2.226
      OmniDevices.ipadPro11, // ios, ratio ~1.432
    ];

    test('prefers the closest aspect ratio within the platform pool', () {
      OmniPixel.debugPlatformOverride = OmniPlatform.ios;
      OmniPixel.configure(size: const Size(800, 1150), devices: devices);
      expect(OmniPixel.instance.designDevice, OmniDevices.ipadPro11);

      OmniPixel.configure(size: const Size(390, 844), devices: devices);
      expect(OmniPixel.instance.designDevice, OmniDevices.iphone13And14);
    });

    test('platform match beats a closer ratio on another platform', () {
      OmniPixel.debugPlatformOverride = OmniPlatform.android;
      // iPhone 13 & 14 is the closer ratio, but Android Compact matches
      // the platform.
      OmniPixel.configure(size: const Size(390, 844), devices: devices);
      expect(OmniPixel.instance.designDevice, OmniDevices.androidCompact);
    });

    test('falls back to all devices when nothing matches the platform', () {
      OmniPixel.debugPlatformOverride = OmniPlatform.windows;
      OmniPixel.configure(size: const Size(390, 844), devices: devices);
      expect(OmniPixel.instance.designDevice, OmniDevices.iphone13And14);
    });

    test('designDeviceOverride skips selection', () {
      OmniPixel.debugPlatformOverride = OmniPlatform.ios;
      OmniPixel.configure(
        size: const Size(390, 844),
        devices: devices,
        designDeviceOverride: OmniDevices.ipadPro11,
      );
      expect(OmniPixel.instance.designDevice, OmniDevices.ipadPro11);
    });
  });

  group('guards', () {
    test('throws a helpful error when used uninitialized', () {
      expect(() => 48.opx, throwsFlutterError);
      expect(() => deviceHeight, throwsFlutterError);
    });

    test('throws on an empty devices list', () {
      expect(
        () => OmniPixel.configure(size: const Size(390, 844), devices: []),
        throwsFlutterError,
      );
    });

    test('throws on an invalid size', () {
      expect(
        () => OmniPixel.configure(
          size: Size.zero,
          devices: const [OmniDevices.iphone13And14],
        ),
        throwsFlutterError,
      );
    });
  });

  group('OmniBuilder', () {
    testWidgets('initializes OmniPixel for the subtree', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      double? captured;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => OmniBuilder(
            devices: const [OmniDevices.iphone13And14],
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              captured = 48.opx;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(captured, 48.0);
      expect(OmniPixel.instance.designDevice, OmniDevices.iphone13And14);
    });

    testWidgets('recomputes after a window-size change', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => OmniBuilder(
            devices: const [OmniDevices.iphone13And14],
            child: child!,
          ),
          home: const SizedBox.shrink(),
        ),
      );
      expect(OmniPixel.instance.scale, 1.0);

      tester.view.physicalSize = const Size(430, 932);
      await tester.pumpAndSettle();
      expect(OmniPixel.instance.scale, closeTo(932 / 844, 1e-9));
    });

    testWidgets(
        'a descendant reading .opx in its own build() re-renders on a '
        'window-size change', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => OmniBuilder(
            devices: const [OmniDevices.iphone13And14],
            child: child!,
          ),
          // Plain .opx inside a descendant's build() — NOT wrapped in
          // OmniResponsiveBuilder / OmniOrientationBuilder, which subscribe
          // to MediaQuery themselves and would mask a frozen subtree.
          home: Builder(
            builder: (context) => Center(
              child: SizedBox(
                key: const ValueKey('sized'),
                width: 100.opx,
                height: 10,
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byKey(const ValueKey('sized'))).width, 100.0);

      tester.view.physicalSize = const Size(430, 932);
      await tester.pumpAndSettle();

      // The singleton updating is not enough — the rendered geometry must
      // reflect the new scale too.
      expect(OmniPixel.instance.scale, closeTo(932 / 844, 1e-9));
      expect(
        tester.getSize(find.byKey(const ValueKey('sized'))).width,
        closeTo(100 * 932 / 844, 1e-6),
      );
    });

    testWidgets(
        'OmniPixel.update(context) propagates to rendered output without '
        'OmniBuilder', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      OmniPixel.configure(
        size: const Size(390, 844),
        devices: const [OmniDevices.iphone13And14],
      );

      // Mounted once and never reconstructed — reproduces "same Widget
      // instance handed back unchanged" without OmniBuilder in the tree.
      final probe = Builder(
        builder: (context) => SizedBox(
          key: const ValueKey('sized'),
          width: 100.opx,
          height: 10,
        ),
      );

      await tester.pumpWidget(MaterialApp(home: Center(child: probe)));
      expect(tester.getSize(find.byKey(const ValueKey('sized'))).width, 100.0);

      tester.view.physicalSize = const Size(430, 932);
      // Let MediaQuery pick up the new metrics. The probe stays frozen at
      // the old width because the same Widget instance is re-offered and
      // nothing marks it dirty — the exact bug scenario.
      await tester.pump();
      expect(tester.getSize(find.byKey(const ValueKey('sized'))).width, 100.0);

      // Simulates a hand-rolled WidgetsBindingObserver.didChangeMetrics
      // that drives OmniPixel manually instead of using OmniBuilder.
      OmniPixel.update(tester.element(find.byType(Center)));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const ValueKey('sized'))).width,
        closeTo(100 * 932 / 844, 1e-6),
      );
    });

    testWidgets('threads breakpoints into OmniPixel and keeps them on resize',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const custom = OmniBreakpoints(maxMobile: 700);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => OmniBuilder(
            devices: const [OmniDevices.iphone13And14],
            breakpoints: custom,
            child: child!,
          ),
          home: const SizedBox.shrink(),
        ),
      );
      expect(OmniPixel.maybeBreakpoints, custom);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.mobile);

      tester.view.physicalSize = const Size(800, 600);
      await tester.pumpAndSettle();
      expect(OmniPixel.maybeBreakpoints, custom);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.tablet);
    });
  });

  group('OmniBreakpoints', () {
    test('defaults classify by width with min-inclusive max-exclusive bounds',
        () {
      const bp = OmniBreakpoints.defaults;
      expect(bp.resolve(0), OmniDeviceType.watch);
      expect(bp.resolve(299.9), OmniDeviceType.watch);
      expect(bp.resolve(300), OmniDeviceType.mobile);
      expect(bp.resolve(599.9), OmniDeviceType.mobile);
      expect(bp.resolve(600), OmniDeviceType.tablet);
      expect(bp.resolve(1023.9), OmniDeviceType.tablet);
      expect(bp.resolve(1024), OmniDeviceType.desktop);
      expect(bp.resolve(5000), OmniDeviceType.desktop);
    });

    test('custom thresholds shift classification', () {
      const bp = OmniBreakpoints(maxWatch: 200, maxMobile: 500, maxTablet: 900);
      expect(bp.resolve(199.9), OmniDeviceType.watch);
      expect(bp.resolve(200), OmniDeviceType.mobile);
      expect(bp.resolve(499.9), OmniDeviceType.mobile);
      expect(bp.resolve(500), OmniDeviceType.tablet);
      expect(bp.resolve(900), OmniDeviceType.desktop);
    });

    test('asserts reject non-ascending or non-positive thresholds', () {
      expect(
        () => OmniBreakpoints(maxWatch: 600, maxMobile: 600),
        throwsAssertionError,
      );
      expect(
        () => OmniBreakpoints(maxMobile: 1024, maxTablet: 1024),
        throwsAssertionError,
      );
      expect(() => OmniBreakpoints(maxWatch: 0), throwsAssertionError);
    });

    test('equality follows the three thresholds', () {
      const a = OmniBreakpoints();
      expect(a, OmniBreakpoints.defaults);
      expect(a.hashCode, OmniBreakpoints.defaults.hashCode);
      const b = OmniBreakpoints(maxMobile: 700);
      expect(b == OmniBreakpoints.defaults, isFalse);
    });
  });

  group('device type on OmniPixel', () {
    const devices = [OmniDevices.iphone13And14];

    test('deviceType classifies the configured width with defaults', () {
      OmniPixel.configure(size: const Size(200, 250), devices: devices);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.watch);
      expect(OmniPixel.instance.isWatch, isTrue);
      expect(OmniPixel.instance.isMobile, isFalse);

      OmniPixel.configure(size: const Size(390, 844), devices: devices);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.mobile);
      expect(OmniPixel.instance.isMobile, isTrue);

      OmniPixel.configure(size: const Size(800, 1280), devices: devices);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.tablet);
      expect(OmniPixel.instance.isTablet, isTrue);

      OmniPixel.configure(size: const Size(1440, 900), devices: devices);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.desktop);
      expect(OmniPixel.instance.isDesktop, isTrue);
      expect(OmniPixel.instance.isWatch, isFalse);
    });

    test('landscape width can promote the device class', () {
      // Same phone as the mobile case above, rotated: width 844 >= 600.
      OmniPixel.configure(size: const Size(844, 390), devices: devices);
      expect(OmniPixel.instance.deviceType, OmniDeviceType.tablet);
    });

    test('configured breakpoints override the defaults', () {
      const custom = OmniBreakpoints(maxMobile: 900, maxTablet: 1200);
      OmniPixel.configure(
        size: const Size(844, 390),
        devices: devices,
        breakpoints: custom,
      );
      expect(OmniPixel.instance.deviceType, OmniDeviceType.mobile);
      expect(OmniPixel.instance.breakpoints, custom);
    });

    test('breakpoints getter falls back to defaults when none configured', () {
      OmniPixel.configure(size: const Size(390, 844), devices: devices);
      expect(OmniPixel.instance.breakpoints, OmniBreakpoints.defaults);
      expect(OmniPixel.maybeBreakpoints, isNull);
    });

    test('reset clears configured breakpoints', () {
      OmniPixel.configure(
        size: const Size(390, 844),
        devices: devices,
        breakpoints: const OmniBreakpoints(maxMobile: 700),
      );
      expect(OmniPixel.maybeBreakpoints, isNotNull);
      OmniPixel.reset();
      expect(OmniPixel.maybeBreakpoints, isNull);
    });

    test('deviceType and breakpoints throw before initialization', () {
      expect(() => OmniPixel.instance.deviceType, throwsFlutterError);
      expect(() => OmniPixel.instance.isMobile, throwsFlutterError);
      expect(() => OmniPixel.instance.breakpoints, throwsFlutterError);
      expect(OmniPixel.maybeBreakpoints, isNull); // never throws
    });
  });

  group('OmniResponsiveBuilder', () {
    // Pumped without OmniBuilder on purpose: the widget must work with
    // OmniPixel uninitialized (setUp has reset it).
    testWidgets(
        'selects the branch matching the window width and reacts '
        'to resizes', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const app = MaterialApp(
        home: OmniResponsiveBuilder(
          watch: SizedBox(key: ValueKey('watch')),
          mobile: SizedBox(key: ValueKey('mobile')),
          tablet: SizedBox(key: ValueKey('tablet')),
          desktop: SizedBox(key: ValueKey('desktop')),
        ),
      );

      tester.view.physicalSize = const Size(250, 300);
      await tester.pumpWidget(app);
      expect(find.byKey(const ValueKey('watch')), findsOneWidget);

      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mobile')), findsOneWidget);

      tester.view.physicalSize = const Size(700, 1000);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tablet')), findsOneWidget);

      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('desktop')), findsOneWidget);
    });

    testWidgets('falls back desktop -> tablet -> mobile and watch -> mobile',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      tester.view.physicalSize = const Size(1280, 800); // desktop width
      await tester.pumpWidget(
        const MaterialApp(
          home: OmniResponsiveBuilder(
            mobile: SizedBox(key: ValueKey('mobile')),
            tablet: SizedBox(key: ValueKey('tablet')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('tablet')), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: OmniResponsiveBuilder(
            mobile: SizedBox(key: ValueKey('mobile')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('mobile')), findsOneWidget);

      tester.view.physicalSize = const Size(250, 300); // watch width
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mobile')), findsOneWidget);
    });

    testWidgets('widget-level breakpoints beat global ones', (tester) async {
      tester.view.physicalSize = const Size(700, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => OmniBuilder(
            devices: const [OmniDevices.iphone13And14],
            // Global rules say 700 is still mobile...
            breakpoints: const OmniBreakpoints(maxMobile: 800),
            child: child!,
          ),
          // ...but the widget's own rules say it is a tablet.
          home: const OmniResponsiveBuilder(
            breakpoints: OmniBreakpoints(maxMobile: 600),
            mobile: SizedBox(key: ValueKey('mobile')),
            tablet: SizedBox(key: ValueKey('tablet')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('tablet')), findsOneWidget);
    });

    testWidgets('global breakpoints apply when the widget has none',
        (tester) async {
      tester.view.physicalSize = const Size(700, 1000); // defaults: tablet
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => OmniBuilder(
            devices: const [OmniDevices.iphone13And14],
            breakpoints: const OmniBreakpoints(maxMobile: 800),
            child: child!,
          ),
          home: const OmniResponsiveBuilder(
            mobile: SizedBox(key: ValueKey('mobile')),
            tablet: SizedBox(key: ValueKey('tablet')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('mobile')), findsOneWidget);
    });
  });

  group('OmniOrientationBuilder', () {
    testWidgets('builds portrait when height >= width and flips on rotation',
        (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: OmniOrientationBuilder(
            portrait: (context) => const SizedBox(key: ValueKey('portrait')),
            landscape: (context) => const SizedBox(key: ValueKey('landscape')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('portrait')), findsOneWidget);

      tester.view.physicalSize = const Size(800, 400);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('landscape')), findsOneWidget);
    });

    testWidgets('square screens count as portrait', (tester) async {
      tester.view.physicalSize = const Size(600, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: OmniOrientationBuilder(
            portrait: (context) => const SizedBox(key: ValueKey('portrait')),
            landscape: (context) => const SizedBox(key: ValueKey('landscape')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('portrait')), findsOneWidget);
    });
  });
}
