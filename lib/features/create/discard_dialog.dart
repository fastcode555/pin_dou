import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../res/tailwind_ext.dart';

/// Asks before leaving the create flow with unsaved work; true = discard.
Future<bool> confirmDiscard(BuildContext context, {required bool isNew}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: (isNew ? '放弃这个新作品？' : '放弃这次修改？').text.ink.f16.mk,
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: '继续编辑'.text.mk),
        TextButton(onPressed: () => Navigator.pop(context, true), child: '放弃'.text.danger.mk),
      ],
    ),
  );
  return ok ?? false;
}
