import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../res/tailwind_ext.dart';
import 'candy/candy_button.dart';
import 'candy/candy_dialog.dart';

/// Asks for one number. [validate] returns an error message, or null when the value is
/// acceptable. Resolves to the accepted value, or null if cancelled.
Future<double?> showNumberDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String? Function(double value) validate,
  String initial = '',
}) =>
    showDialog<double>(
      context: context,
      builder: (context) =>
          _NumberDialog(title: title, message: message, validate: validate, initial: initial),
    );

class _NumberDialog extends StatefulWidget {
  final String title;
  final String message;
  final String? Function(double value) validate;
  final String initial;

  const _NumberDialog({
    required this.title,
    required this.message,
    required this.validate,
    required this.initial,
  });

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(_controller.text.trim());
    final error = v == null || !v.isFinite ? '请输入数字' : widget.validate(v);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => CandyDialog(
        title: widget.title,
        content: column.min.crossStart.spacing12.children([
          widget.message.text.inkSub.f14.mk,
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(errorText: _error),
          ),
        ]),
        actions: [
          CandyButton(style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context), child: '取消'.text.mk),
          CandyButton(style: CandyButtonStyle.primary, onPressed: _submit, child: '确定'.text.mk),
        ],
      );
}
