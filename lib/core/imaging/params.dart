import 'bilateral.dart';

enum Preset { cartoon, portrait, pet, scenery }

class ProcessParams {
  final Preset preset;
  final int colorCount;
  final Smoothing smoothing;
  final int contrast;
  final int saturation;
  final int brightness;
  final bool dither;
  final bool outline;
  final int? outlineColorIndex;
  final int orphanThreshold;
  final bool onlyOwned;

  /// Each cell takes the color of its larger pixel group instead of the mean.
  final bool majority;

  /// Thicken the dark lines already in the picture (eyes, mouth, contours).
  final bool comic;

  /// 0–100: how faint and thin a line may be and still be kept.
  final int comicStrength;

  const ProcessParams({
    required this.preset,
    required this.colorCount,
    required this.smoothing,
    required this.contrast,
    required this.saturation,
    this.brightness = 0,
    this.dither = false,
    required this.outline,
    this.outlineColorIndex,
    required this.orphanThreshold,
    this.onlyOwned = false,
    this.majority = false,
    this.comic = false,
    this.comicStrength = 50,
  });

  /// Initial values from design §7.3.
  factory ProcessParams.forPreset(Preset p) => switch (p) {
        Preset.cartoon => const ProcessParams(
            preset: Preset.cartoon,
            colorCount: 16,
            smoothing: Smoothing.off,
            contrast: 0,
            saturation: 0,
            outline: false,
            orphanThreshold: 1),
        Preset.portrait => const ProcessParams(
            preset: Preset.portrait,
            colorCount: 20,
            smoothing: Smoothing.medium,
            contrast: 10,
            saturation: 15,
            outline: true,
            orphanThreshold: 2),
        Preset.pet => const ProcessParams(
            preset: Preset.pet,
            colorCount: 20,
            smoothing: Smoothing.medium,
            contrast: 10,
            saturation: 10,
            outline: true,
            orphanThreshold: 2),
        Preset.scenery => const ProcessParams(
            preset: Preset.scenery,
            colorCount: 28,
            smoothing: Smoothing.weak,
            contrast: 5,
            saturation: 10,
            outline: false,
            orphanThreshold: 2),
      };

  ProcessParams copyWith({
    Preset? preset,
    int? colorCount,
    Smoothing? smoothing,
    int? contrast,
    int? saturation,
    int? brightness,
    bool? dither,
    bool? outline,
    int? outlineColorIndex,
    int? orphanThreshold,
    bool? onlyOwned,
    bool? majority,
    bool? comic,
    int? comicStrength,
  }) =>
      ProcessParams(
        preset: preset ?? this.preset,
        colorCount: colorCount ?? this.colorCount,
        smoothing: smoothing ?? this.smoothing,
        contrast: contrast ?? this.contrast,
        saturation: saturation ?? this.saturation,
        brightness: brightness ?? this.brightness,
        dither: dither ?? this.dither,
        outline: outline ?? this.outline,
        outlineColorIndex: outlineColorIndex ?? this.outlineColorIndex,
        orphanThreshold: orphanThreshold ?? this.orphanThreshold,
        onlyOwned: onlyOwned ?? this.onlyOwned,
        majority: majority ?? this.majority,
        comic: comic ?? this.comic,
        comicStrength: comicStrength ?? this.comicStrength,
      );

  @override
  bool operator ==(Object other) =>
      other is ProcessParams &&
      other.preset == preset &&
      other.colorCount == colorCount &&
      other.smoothing == smoothing &&
      other.contrast == contrast &&
      other.saturation == saturation &&
      other.brightness == brightness &&
      other.dither == dither &&
      other.outline == outline &&
      other.outlineColorIndex == outlineColorIndex &&
      other.orphanThreshold == orphanThreshold &&
      other.onlyOwned == onlyOwned &&
      other.majority == majority &&
      other.comic == comic &&
      other.comicStrength == comicStrength;

  @override
  int get hashCode => Object.hash(preset, colorCount, smoothing, contrast,
      saturation, brightness, dither, outline, outlineColorIndex,
      orphanThreshold, onlyOwned, majority, comic, comicStrength);
}
