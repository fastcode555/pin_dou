part of 'tailwind_ext.dart';

extension ColorExt<T extends ColorBuilder> on T {
  T get brand => this..color(Colours.brand);

  T get brandDeep => this..color(Colours.brandDeep);

  T get brandSoft => this..color(Colours.brandSoft);

  T get brandText => this..color(Colours.brandText);

  T get bg => this..color(Colours.bg);

  T get dot => this..color(Colours.dot);

  T get card => this..color(Colours.card);

  T get cardEdge => this..color(Colours.cardEdge);

  T get ink => this..color(Colours.ink);

  T get inkSub => this..color(Colours.inkSub);

  T get divider => this..color(Colours.divider);

  T get danger => this..color(Colours.danger);

  T get candyYellow => this..color(Colours.candyYellow);

  T get candyYellowDeep => this..color(Colours.candyYellowDeep);

  T get candyMint => this..color(Colours.candyMint);

  T get candyMintDeep => this..color(Colours.candyMintDeep);

  T get candySky => this..color(Colours.candySky);

  T get candySkyDeep => this..color(Colours.candySkyDeep);
}

extension BorderColorExt<T extends BorderColorBuilder> on T {
  T get borderBrand => this..borderColor = Colours.brand;

  T get borderBrandDeep => this..borderColor = Colours.brandDeep;

  T get borderBrandSoft => this..borderColor = Colours.brandSoft;

  T get borderBrandText => this..borderColor = Colours.brandText;

  T get borderBg => this..borderColor = Colours.bg;

  T get borderDot => this..borderColor = Colours.dot;

  T get borderCard => this..borderColor = Colours.card;

  T get borderCardEdge => this..borderColor = Colours.cardEdge;

  T get borderInk => this..borderColor = Colours.ink;

  T get borderInkSub => this..borderColor = Colours.inkSub;

  T get borderDivider => this..borderColor = Colours.divider;

  T get borderDanger => this..borderColor = Colours.danger;

  T get borderCandyYellow => this..borderColor = Colours.candyYellow;

  T get borderCandyYellowDeep => this..borderColor = Colours.candyYellowDeep;

  T get borderCandyMint => this..borderColor = Colours.candyMint;

  T get borderCandyMintDeep => this..borderColor = Colours.candyMintDeep;

  T get borderCandySky => this..borderColor = Colours.candySky;

  T get borderCandySkyDeep => this..borderColor = Colours.candySkyDeep;
}

extension TextColorExt<T extends TextColorBuilder> on T {
  T get textBrand => this..textColor(Colours.brand);

  T get textBrandDeep => this..textColor(Colours.brandDeep);

  T get textBrandSoft => this..textColor(Colours.brandSoft);

  T get textBrandText => this..textColor(Colours.brandText);

  T get textBg => this..textColor(Colours.bg);

  T get textDot => this..textColor(Colours.dot);

  T get textCard => this..textColor(Colours.card);

  T get textCardEdge => this..textColor(Colours.cardEdge);

  T get textInk => this..textColor(Colours.ink);

  T get textInkSub => this..textColor(Colours.inkSub);

  T get textDivider => this..textColor(Colours.divider);

  T get textDanger => this..textColor(Colours.danger);

  T get textCandyYellow => this..textColor(Colours.candyYellow);

  T get textCandyYellowDeep => this..textColor(Colours.candyYellowDeep);

  T get textCandyMint => this..textColor(Colours.candyMint);

  T get textCandyMintDeep => this..textColor(Colours.candyMintDeep);

  T get textCandySky => this..textColor(Colours.candySky);

  T get textCandySkyDeep => this..textColor(Colours.candySkyDeep);
}
