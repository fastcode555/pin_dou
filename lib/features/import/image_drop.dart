import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:path/path.dart' as p;

import '../../res/colours.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/bead_art.dart';

/// Said when a drop holds no picture.
const onlyImagesMessage = '只能拖入图片（PNG、JPG 等）';

/// Extensions of the pictures a drop can start a work from (what the image decoder reads).
const droppableImageExtensions = {'.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp', '.heic', '.heif'};

/// The first of [files] that looks like a picture, by its extension in any case.
XFile? firstDroppedImage(List<XFile> files) {
  for (final f in files) {
    if (droppableImageExtensions.contains(p.extension(f.path).toLowerCase())) return f;
  }
  return null;
}

/// Bytes of a dropped [file]. A sandboxed macOS app may read a file dragged in from Finder only while it
/// holds the security-scoped bookmark the drop came with.
Future<Uint8List> readDropped(XFile file) async {
  final bookmark = file is DropItem ? file.extraAppleBookmark : null;
  if (bookmark == null || bookmark.isEmpty) return file.readAsBytes();
  await DesktopDrop.instance.startAccessingSecurityScopedResource(bookmark: bookmark);
  try {
    return await file.readAsBytes();
  } finally {
    await DesktopDrop.instance.stopAccessingSecurityScopedResource(bookmark: bookmark);
  }
}

/// Lets a picture be dragged onto [child] from the desktop: while a file hovers, a candy sign says where to
/// let go; a dropped picture goes to [onImage], a drop with none to [onRejected]. Only where [enabled] (the
/// desktop; elsewhere it is just [child]), and only while its page is showing: a page covered by another,
/// or a tab not shown, has its tickers off, so one drop never reaches two pages.
class ImageDropZone extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final ValueChanged<XFile> onImage;
  final VoidCallback onRejected;

  const ImageDropZone({
    super.key,
    required this.child,
    required this.enabled,
    required this.onImage,
    required this.onRejected,
  });

  @override
  State<ImageDropZone> createState() => _ImageDropZoneState();
}

class _ImageDropZoneState extends State<ImageDropZone> {
  bool _hovering = false;

  void _hover(bool on) {
    if (on != _hovering) setState(() => _hovering = on);
  }

  void _done(DropDoneDetails details) {
    _hover(false);
    final image = firstDroppedImage(details.files);
    if (image == null) {
      widget.onRejected();
    } else {
      widget.onImage(image);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final on = TickerMode.of(context);
    return DropTarget(
      enable: on,
      onDragEntered: (_) => _hover(true),
      onDragExited: (_) => _hover(false),
      onDragDone: _done,
      child: stack.children([
        positioned.l0.t0.r0.b0.child(widget.child),
        if (on && _hovering) positioned.l0.t0.r0.b0.child(IgnorePointer(child: _DropSign())),
      ]),
    );
  }
}

class _DropSign extends StatelessWidget {
  @override
  Widget build(BuildContext context) => container.p16.child(
        container.rounded20.border3.borderBrand.color(Colours.bg.withValues(alpha: 0.92)).center.child(
              column.min.center.spacing12.children([
                row.min.spacing8.children(const [
                  BeadDot(color: Colours.brand, size: 22),
                  BeadDot(color: Colours.candyYellow, size: 22),
                  BeadDot(color: Colours.candyMint, size: 22),
                ]),
                '松开图片，马上开始'.text.ink.f20.w800.mk,
                'PNG、JPG 等图片都可以'.text.inkSub.f14.mk,
              ]),
            ),
      );
}
