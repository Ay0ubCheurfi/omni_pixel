## 0.2.1

- Fix: `.opx` / `.h` / `.w` / `.dh` / `.dw` read directly in a descendant's `build()` now re-render on window resize and orientation change. Previously `OmniBuilder` updated the singleton but returned the same `child` instance, so Flutter skipped rebuilding the subtree and stale values stayed on screen until something else rebuilt it (on web: until a page refresh). `OmniBuilder` and `OmniPixel.update(context)` now force-rebuild the subtree after re-reading the metrics. Widgets that subscribe to `MediaQuery` themselves (`OmniResponsiveBuilder`, `OmniOrientationBuilder`) were unaffected.

## 0.2.0

- `OmniResponsiveBuilder`: picks a widget per device class (watch / mobile / tablet / desktop) by screen width, with fallback cascade desktop → tablet → mobile and watch → mobile. Works with or without OmniPixel initialized.
- `OmniOrientationBuilder`: portrait / landscape builders based on the screen orientation (a square screen counts as portrait). Omni-prefixed so it never shadows Flutter's `OrientationBuilder`.
- `OmniDeviceType` enum and `OmniBreakpoints`: customizable width thresholds (defaults 300 / 600 / 1024), min-inclusive / max-exclusive like `OmniMultiplier`.
- Global breakpoints via `OmniBuilder(breakpoints: ...)` / `OmniPixel.init` / `configure`; a per-widget `breakpoints` on `OmniResponsiveBuilder` overrides them.
- `OmniPixel` additions: `deviceType`, `breakpoints`, static `maybeBreakpoints`, `isWatch` / `isMobile` / `isTablet` / `isDesktop`, public `sizeOf(context)`; `reset()` clears breakpoints; `debugDescription()` includes the device class.

## 0.1.0

- Initial release.
- `OmniDevice` design frames with Figma presets (`OmniDevices`).
- `OmniMultiplier` rules: aspect-ratio ranges + platform, min-inclusive / max-exclusive.
- `OmniPixel` core engine: longest-side `.opx` scaling, automatic design-device selection, multiplier resolution, context-free `configure` for tests.
- `OmniBuilder` widget wired to orientation and window-size changes.
- `num` extensions: `.opx`, `.h`, `.w`, `.dh`, `.dw`, `.ls`, `.ss`.
