import 'omni_platform.dart';

/// A scaling rule set by the developer.
///
/// When the current device's aspect ratio (longest side / shortest side)
/// falls inside `[minRatio, maxRatio)` — and [platform] matches — the rule's
/// [multiplier] is applied to `.opx`, `.h` and `.w` values.
///
/// Ranges are **min-inclusive, max-exclusive**, so adjacent rules like
/// `between(1.78, 2.04)` and `between(2.04, 2.16)` can never both match the
/// same ratio (a boundary bug the classic if/else-chain approach suffers
/// from).
///
/// Matching precedence, resolved by `OmniPixel`:
/// 1. Rules whose [platform] equals the current platform, in list order.
/// 2. Rules with `platform == null` (any platform), in list order.
/// 3. No match → multiplier defaults to `1.0`.
class OmniMultiplier {
  /// Inclusive lower bound of the aspect-ratio range. Defaults to `0`.
  final double minRatio;

  /// Exclusive upper bound of the aspect-ratio range.
  /// Defaults to [double.infinity].
  final double maxRatio;

  /// The factor applied when this rule matches. `1.0` means "no change".
  final double multiplier;

  /// Platform this rule applies to. `null` means every platform.
  final OmniPlatform? platform;

  const OmniMultiplier({
    required this.multiplier,
    this.minRatio = 0,
    this.maxRatio = double.infinity,
    this.platform,
  })  : assert(multiplier > 0, 'multiplier must be > 0'),
        assert(minRatio >= 0, 'minRatio must be >= 0'),
        assert(minRatio < maxRatio, 'minRatio must be < maxRatio');

  /// Matches every ratio strictly below [ratio].
  ///
  /// ```dart
  /// OmniMultiplier.below(1.78, 0.95) // squarish screens: shrink 5%
  /// ```
  const OmniMultiplier.below(
    double ratio,
    double multiplier, {
    OmniPlatform? platform,
  }) : this(multiplier: multiplier, maxRatio: ratio, platform: platform);

  /// Matches every ratio at or above [ratio].
  ///
  /// ```dart
  /// OmniMultiplier.above(2.16, 1.05, platform: OmniPlatform.android)
  /// ```
  const OmniMultiplier.above(
    double ratio,
    double multiplier, {
    OmniPlatform? platform,
  }) : this(multiplier: multiplier, minRatio: ratio, platform: platform);

  /// Matches ratios in `[min, max)`.
  ///
  /// ```dart
  /// OmniMultiplier.between(2.04, 2.16, 1.02)
  /// ```
  const OmniMultiplier.between(
    double min,
    double max,
    double multiplier, {
    OmniPlatform? platform,
  }) : this(
          multiplier: multiplier,
          minRatio: min,
          maxRatio: max,
          platform: platform,
        );

  /// Whether [ratio] falls inside this rule's range.
  bool contains(double ratio) => ratio >= minRatio && ratio < maxRatio;

  @override
  String toString() =>
      'OmniMultiplier([$minRatio, $maxRatio) -> x$multiplier'
      '${platform == null ? '' : ', ${platform!.name}'})';
}
