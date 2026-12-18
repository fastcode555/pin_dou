# PinDou — Bead Pattern Maker

[简体中文](../../README.md) | **English** | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md)

Turn any picture into a fuse bead pattern. PinDou targets 2.6 mm mini beads on square pegboards. It splits the pattern across boards and labels every bead with its color code. You can follow the pattern on screen or print it 1:1 and lay it under your pegboard.

Runs on Android, iOS, macOS, Windows and Linux.

**[⬇ Download the latest release](https://github.com/fastcode555/pin_dou/releases/latest)**

## Examples

Each picture below was turned into 52×52, 78×78 and 104×104 patterns. Click a pattern to open it full size.

| Original | 52 × 52 | 78 × 78 | 104 × 104 |
|:---:|:---:|:---:|:---:|
| <img src="../../pictures/1_picture.jpg" width="180"> | <a href="../../pictures/1_52x52.jpg"><img src="../../pictures/1_52x52.jpg" width="180"></a> | <a href="../../pictures/1_78x78.jpg"><img src="../../pictures/1_78x78.jpg" width="180"></a> | <a href="../../pictures/1_104x104.jpg"><img src="../../pictures/1_104x104.jpg" width="180"></a> |
| <img src="../../pictures/2_picture.jpg" width="180"> | <a href="../../pictures/2_52x52.jpg"><img src="../../pictures/2_52x52.jpg" width="180"></a> | <a href="../../pictures/2_78x78.jpg"><img src="../../pictures/2_78x78.jpg" width="180"></a> | <a href="../../pictures/2_104x104.jpg"><img src="../../pictures/2_104x104.jpg" width="180"></a> |

An exported pattern image includes:

- the color code on every bead;
- row and column numbers around the edges;
- a bold line every 13 cells for easy counting;
- lines where one board ends and the next begins;
- a color legend at the bottom, sorted by how many beads each color needs.

<p align="center"><img src="../../pictures/2_52x52.jpg" width="640"></p>

## Features

### From picture to pattern

- **Import**: choose an image from your photos or take a picture. On desktop, open a file. You can make a rough crop first.
- **Background removal** (optional):
  - automatic subject cut-out (on phones, using the system's subject detection);
  - solid-color background removal;
  - magic wand;
  - eraser and restore brush.
- **Size and framing**:
  - by boards: pick the board type (52, 78 or 104 pegs) and how many boards across and down;
  - by width: enter the finished width in cm.
  - Then drag and zoom the preview to choose the area to keep. The pattern can be centered or aligned to the top-left.
- **Generate**:
  - color palettes: MARD 221 and MARD 291;
  - presets: cartoon, portrait, pet;
  - adjustable brightness, contrast, smoothing and dithering;
  - stray-bead cleanup, majority color per cell, and comic lines (darkens lines already in the picture, such as eyes and mouth);
  - "Only colors I own" builds the pattern from your bead inventory;
  - compare the original and the pattern side by side.

### Editing and beading

- **Editor**:
  - brush, eraser, eyedropper, paint bucket and replace-a-color;
  - undo and redo;
  - toggles for color codes and the grid;
  - keyboard shortcuts and mouse-wheel zoom on desktop.
- **Board overview**: boards are named A1, A2, B1… (letters for rows, numbers for columns). Each board has its own pattern and bead count. Counts are checked against your inventory, so you can see which colors you have enough of and which are short.
- **Bead mode**:
  - one board fills the screen; step to the previous or next board.
  - Tap a color to highlight only that color.
  - Tap cells to mark them as placed. Long-press a color to mark all of it at once.
  - A completion percentage is shown, and progress is saved automatically.
  - Mirroring is available, and the screen stays on while you work.

### Export and print

- **Images**:
  - the whole pattern or one image per board, as PNG or JPG;
  - on phones, save to the photo library or share;
  - on desktop, save to files.
- **1:1 printable PDF**:
  - printed at true size from your calibrated peg pitch, with a 10 cm calibration ruler on every page;
  - A4 or A3 paper; boards too large for one page are split across pages, with join lines marked;
  - ends with a thumbnail of the whole pattern and the bead list.
- **Bead list**: copy or share it to take shopping.
- **Mirror**: flip left to right, for ironing from the back or placing the printout under the board.

### Projects and settings

- **My projects**: stored on your device; duplicate, rename or delete them.
- **My beads**: record which colors you own, and how many, for each palette.
- **Settings**:
  - default palette, default board type and print paper;
  - ruler numbering on whole-pattern images: restart at 1 on every board, or count across the whole image;
  - peg pitch calibration: measure from peg 1 to peg 52 on a 52-peg board;
  - ironing shrinkage;
  - color value corrections.

## Download

Get the package for your platform from [Releases](https://github.com/fastcode555/pin_dou/releases/latest). A new release is built on every push. The version number is the build time in Beijing time (year, month, day, hour, minute).

| Platform | File | Notes |
|---|---|---|
| Android | `*-android.apk` | Install directly |
| iOS | `*-ios-unsigned.ipa` | Unsigned; sign it yourself or install with a sideloading tool |
| macOS | `*-macos.dmg` | Drag to Applications. If macOS blocks the first launch, right-click the app and choose Open |
| Windows | `*-windows-setup.exe` | Installer |
| Linux | `*-linux-x64.tar.gz` | Extract and run `pin_dou` |

The app's interface is in Simplified Chinese.

## Development

Built with Flutter 3.27. The UI depends on [flutter_tailwind](https://github.com/fastcode555/flutter_tailwind) as a path dependency. Clone it next to this repository; you need commit `b7dfcd4` or later:

```bash
git clone https://github.com/fastcode555/flutter_tailwind.git ../flutter_tailwind
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generate drift code
flutter run
flutter test
```

## Data

Palette data comes from [HansBug/pindou-color-data](https://github.com/HansBug/pindou-color-data) (MIT).
