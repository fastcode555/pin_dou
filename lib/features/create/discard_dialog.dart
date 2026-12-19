import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../common/candy/candy_button.dart';
import '../common/candy/candy_dialog.dart';

/// Asks before leaving the create flow with unsaved work; true = discard.
Future<bool> confirmDiscard(BuildContext context, {required bool isNew}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => CandyDialog(
      title: isNew ? '放弃这个新作品？' : '放弃这次修改？',
      actions: [
        CandyButton(
            style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context, false), child: '继续编辑'.text.mk),
        CandyButton(style: CandyButtonStyle.danger, onPressed: () => Navigator.pop(context, true), child: '放弃'.text.mk),
      ],
    ),
  );
  return ok ?? false;
}
