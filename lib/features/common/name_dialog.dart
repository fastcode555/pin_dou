import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../data/project_store.dart';
import 'candy/candy_button.dart';
import 'candy/candy_dialog.dart';

/// Asks for a project name; returns the trimmed name, or null when cancelled.
/// [onSubmit] runs before the dialog closes; an [ArgumentError] from it keeps
/// the dialog open with the name error.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String initial,
  Future<void> Function(String name)? onSubmit,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: title, initial: initial, onSubmit: onSubmit),
    );

class _NameDialog extends StatefulWidget {
  final String title;
  final String initial;
  final Future<void> Function(String name)? onSubmit;

  const _NameDialog({required this.title, required this.initial, this.onSubmit});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      final name = validProjectName(_controller.text);
      await widget.onSubmit?.call(name);
      if (mounted) Navigator.pop(context, name);
    } on ArgumentError {
      setState(() => _error = '名称不能为空，且不超过 $maxProjectNameLength 个字');
    }
  }

  @override
  Widget build(BuildContext context) => CandyDialog(
        title: widget.title,
        content: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          CandyButton(style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context), child: '取消'.text.mk),
          CandyButton(style: CandyButtonStyle.primary, onPressed: _submit, child: '确定'.text.mk),
        ],
      );
}
