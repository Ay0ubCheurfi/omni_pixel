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
  });
}
