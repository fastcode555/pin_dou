part of 'tailwind_ext.dart';

extension ColorExt<T extends ColorBuilder> on T {
  T get brand => this..color(Colours.brand);

  T get bg => this..color(Colours.bg);

  T get card => this..color(Colours.card);

  T get ink => this..color(Colours.ink);

  T get inkSub => this..color(Colours.inkSub);

  T get divider => this..color(Colours.divider);

  T get danger => this..color(Colours.danger);
}

extension BorderColorExt<T extends BorderColorBuilder> on T {
  T get borderBrand => this..borderColor = Colours.brand;

  T get borderBg => this..borderColor = Colours.bg;

  T get borderCard => this..borderColor = Colours.card;

  T get borderInk => this..borderColor = Colours.ink;

  T get borderInkSub => this..borderColor = Colours.inkSub;

  T get borderDivider => this..borderColor = Colours.divider;

  T get borderDanger => this..borderColor = Colours.danger;
}

extension TextColorExt<T extends TextColorBuilder> on T {
  T get textBrand => this..textColor(Colours.brand);

  T get textBg => this..textColor(Colours.bg);

  T get textCard => this..textColor(Colours.card);

  T get textInk => this..textColor(Colours.ink);

  T get textInkSub => this..textColor(Colours.inkSub);

  T get textDivider => this..textColor(Colours.divider);

  T get textDanger => this..textColor(Colours.danger);
}
