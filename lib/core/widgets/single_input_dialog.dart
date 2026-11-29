import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

/// Lifecycle-safe single-field input dialog that owns its
/// [TextEditingController] inside [State] so dismissing the dialog via the
/// modal barrier or back button never disposes the controller mid-animation.
class SingleInputDialog extends StatefulWidget {
  const SingleInputDialog({
    super.key,
    required this.title,
    this.initialValue = '',
    this.hintText,
    this.suffixText,
    this.confirmLabel = 'حفظ',
    this.cancelLabel = 'إلغاء',
    this.keyboardType = TextInputType.text,
    this.autofocus = false,
  });

  final String title;
  final String initialValue;
  final String? hintText;
  final String? suffixText;
  final String confirmLabel;
  final String cancelLabel;
  final TextInputType keyboardType;
  final bool autofocus;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    String initialValue = '',
    String? hintText,
    String? suffixText,
    String confirmLabel = 'حفظ',
    String cancelLabel = 'إلغاء',
    TextInputType keyboardType = TextInputType.text,
    bool autofocus = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => SingleInputDialog(
        title: title,
        initialValue: initialValue,
        hintText: hintText,
        suffixText: suffixText,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        keyboardType: keyboardType,
        autofocus: autofocus,
      ),
    );
  }

  @override
  State<SingleInputDialog> createState() => _SingleInputDialogState();
}

class _SingleInputDialogState extends State<SingleInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        side: BorderSide(color: context.borderColor),
      ),
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: widget.keyboardType,
        autofocus: widget.autofocus,
        onSubmitted: (_) => _confirm(),
        decoration: InputDecoration(
          hintText: widget.hintText,
          suffixText: widget.suffixText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            widget.cancelLabel,
            style: TextStyle(color: context.textSecondaryColor),
          ),
        ),
        ElevatedButton(
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(100, 44),
            maximumSize: const Size(140, 44),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
