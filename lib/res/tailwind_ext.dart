import 'package:flutter_tailwind/flutter_tailwind.dart';

import 'candy_theme.dart';
import 'colours.dart';

part 'tailwind_ext.g.dart';

/// The small Latin pixel font, for numbers and short English labels only.
extension PixelFontExt<T extends TextFeature> on T {
  T get pixel => fontFamily(pixelFont);
}
