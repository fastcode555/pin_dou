import 'bilateral.dart';
import 'compose.dart';
import 'params.dart';

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  if (name == null) return fallback;
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw FormatException('unknown ${T.toString()} "$name"');
}

Map<String, Object?> paramsToJson(ProcessParams p) => {
      'preset': p.preset.name,
      'colorCount': p.colorCount,
      'smoothing': p.smoothing.name,
      'contrast': p.contrast,
      'saturation': p.saturation,
      'brightness': p.brightness,
      'dither': p.dither,
      'outline': p.outline,
      'outlineColorIndex': p.outlineColorIndex,
      'orphanThreshold': p.orphanThreshold,
      'onlyOwned': p.onlyOwned,
      'majority': p.majority,
      'comic': p.comic,
      'comicStrength': p.comicStrength,
    };

/// Missing fields take the preset's defaults, so older saved data still loads.
ProcessParams paramsFromJson(Map<String, Object?> j) {
  final preset = _enumByName(Preset.values, j['preset'], Preset.cartoon);
  final d = ProcessParams.forPreset(preset);
  int intOr(String k, int fallback) => (j[k] as num?)?.toInt() ?? fallback;
  bool boolOr(String k, bool fallback) => (j[k] as bool?) ?? fallback;
  return ProcessParams(
    preset: preset,
    colorCount: intOr('colorCount', d.colorCount),
    smoothing: _enumByName(Smoothing.values, j['smoothing'], d.smoothing),
    contrast: intOr('contrast', d.contrast),
    saturation: intOr('saturation', d.saturation),
    brightness: intOr('brightness', d.brightness),
    dither: boolOr('dither', d.dither),
    outline: boolOr('outline', d.outline),
    outlineColorIndex: (j['outlineColorIndex'] as num?)?.toInt(),
    orphanThreshold: intOr('orphanThreshold', d.orphanThreshold),
    onlyOwned: boolOr('onlyOwned', d.onlyOwned),
    majority: boolOr('majority', d.majority),
    comic: boolOr('comic', d.comic),
    comicStrength: intOr('comicStrength', d.comicStrength),
  );
}

Map<String, Object?> compositionToJson(Composition c) => {
      'fit': c.fit.name,
      'zoom': c.zoom,
      'offsetX': c.offsetX,
      'offsetY': c.offsetY,
      'align': c.align.name,
    };

Composition compositionFromJson(Map<String, Object?> j) {
  const d = Composition();
  double numOr(String k, double fallback) => (j[k] as num?)?.toDouble() ?? fallback;
  return Composition(
    fit: _enumByName(FitMode.values, j['fit'], d.fit),
    zoom: numOr('zoom', d.zoom),
    offsetX: numOr('offsetX', d.offsetX),
    offsetY: numOr('offsetY', d.offsetY),
    align: _enumByName(GridAlign.values, j['align'], d.align),
  );
}
