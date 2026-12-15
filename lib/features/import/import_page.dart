import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../res/tailwind_ext.dart';
import '../common/image_codec.dart';
import '../create/draft.dart';
import 'image_importer.dart';

/// F1: pick or shoot a photo, crop it roughly, then go on to size & composition.
class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  bool _busy = false;

  Future<void> _import(ImportSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(imageImporterProvider).pickAndCrop(source);
      if (bytes == null || !mounted) return; // cancelled
      final image = await decodeForProcessing(bytes);
      final png = await encodePng(image);
      await ref.read(draftProvider.notifier).start(source: image, sourcePng: png);
      if (mounted) context.push('/create/size');
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: e.message.text.mk));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: '新建作品'.text.f18.medium.mk),
      body: column.crossStretch.p20.spacing16.children([
        _SourceCard(
          icon: Icons.photo_library_outlined,
          title: '从相册选择',
          enabled: !_busy,
          onTap: () => _import(ImportSource.gallery),
        ),
        _SourceCard(
          icon: Icons.photo_camera_outlined,
          title: '拍照',
          enabled: !_busy,
          onTap: () => _import(ImportSource.camera),
        ),
        '先粗裁掉不要的部分，精确构图在下一步'.text.inkSub.f13.center.mk,
        if (_busy) '正在读取图片…'.text.inkSub.f13.center.mk,
      ]),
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
  Widget build(BuildContext context) => container.card.rounded12.cardShadow.p20
      .child(row.spacing12.children([
        icon.icon.brand.s28.mk,
        title.text.ink.f16.medium.mk,
      ]))
      .click(onTap: enabled ? onTap : null);
}
