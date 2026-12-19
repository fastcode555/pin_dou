import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../platform/platform_caps.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/candy_card.dart';
import '../common/image_codec.dart';
import '../create/draft.dart';
import 'image_drop.dart';
import 'image_importer.dart';

/// F1: pick or shoot a photo, crop it roughly, then go on to size & composition. On desktop a picture
/// can also be dropped onto the page, or onto the works tab, which opens this page with it as [dropped].
class ImportPage extends ConsumerStatefulWidget {
  final XFile? dropped;

  const ImportPage({super.key, this.dropped});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final dropped = widget.dropped;
    if (dropped != null) WidgetsBinding.instance.addPostFrameCallback((_) => _drop(dropped));
  }

  Future<void> _import(ImportSource source) => _start(() => ref.read(imageImporterProvider).pickAndCrop(source));

  /// A dropped picture goes the same way as a picked one, without the file dialog.
  Future<void> _drop(XFile file) => _start(() => readDropped(file));

  Future<void> _start(Future<Uint8List?> Function() read) async {
    if (_busy) return;
    setState(() => _busy = true);
    final draft = ref.read(draftProvider.notifier);
    try {
      final bytes = await read();
      if (bytes == null || !mounted) return; // cancelled, or the page was left
      final image = await decodeForProcessing(bytes);
      if (!mounted) return;
      final png = await encodePng(image);
      if (!mounted) return;
      await draft.start(source: image, sourcePng: png);
      if (mounted) context.push('/create/background');
    } on FormatException catch (e) {
      _toast(e.message);
    } on PlatformException catch (e) {
      _toast(switch (e.code) {
        'camera_access_denied' || 'camera_access_restricted' => '没有相机权限，请到系统设置里允许「拼豆图纸」使用相机',
        'photo_access_denied' || 'photo_access_restricted' => '没有相册权限，请到系统设置里允许「拼豆图纸」访问照片',
        _ => _unreadable,
      });
    } on Exception {
      // Cropper or file failures: nothing the user can fix but another picture.
      _toast(_unreadable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static const _unreadable = '这张图片打不开，换一张试试';

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: message.text.mk));
  }

  @override
  Widget build(BuildContext context) {
    final caps = ref.watch(platformCapsProvider);
    return Scaffold(
      appBar: AppBar(title: '新建作品'.text.f18.bold.mk),
      body: ImageDropZone(
        enabled: caps.isDesktop, // a drop while busy is ignored like a second tap
        onImage: _drop,
        onRejected: () => _toast(onlyImagesMessage),
        child: column.crossStretch.p20.spacing16.children([
        _SourceCard(
          icon: Icons.photo_library_outlined,
          title: caps.isDesktop ? '从文件选择' : '从相册选择',
          enabled: !_busy,
          onTap: () => _import(ImportSource.gallery),
        ),
        if (caps.hasCamera)
          _SourceCard(
            icon: Icons.photo_camera_outlined,
            title: '拍照',
            enabled: !_busy,
            onTap: () => _import(ImportSource.camera),
          ),
        (caps.canCrop ? '先粗裁掉不要的部分，精确构图在下一步' : '选好图片后，在下一步调整构图').text.inkSub.f13.center.mk,
        if (caps.isDesktop) '也可以把图片直接拖进窗口'.text.inkSub.f13.center.mk,
        if (_busy) '正在读取图片…'.text.inkSub.f13.center.mk,
        ]),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool enabled;
  final VoidCallback onTap;

  const _SourceCard({required this.icon, required this.title, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) => CandyCard(
        onTap: enabled ? onTap : null,
        padding: const EdgeInsets.all(18),
        child: row.spacing14.children([
          container.s48.brandSoft.rounded14.center.child(icon.icon.white.s26.mk),
          container.expanded.child(title.text.ink.f17.bold.mk),
          Icons.chevron_right.icon.inkSub.s24.mk,
        ]),
      );
}
