import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// A dialog with one text field that returns what was typed (trimmed), or
/// null if cancelled.
///
/// Use this instead of building an [AlertDialog] around a
/// [TextEditingController] created and disposed by the caller: the caller's
/// `dispose()` runs as soon as the dialog's future completes, while the
/// dialog is still animating out and its [TextField] still listens to the
/// controller — "A TextEditingController was used after being disposed".
/// Here the dialog's own State owns the controller, so it is disposed only
/// once the dialog has left the tree.
class TextInputDialog extends StatefulWidget {
  const TextInputDialog({
    required this.title,
    this.message,
    this.initialText = '',
    this.labelText,
    this.hintText,
    this.helperText,
    this.prefixText,
    this.suffixText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.maxLines = 1,
    this.validator,
    this.confirmLabel = 'OK',
    this.cancelLabel = 'Cancel',
    super.key,
  });

  /// Shows the dialog; resolves to the trimmed text, or null if cancelled.
  static Future<String?> show({
    required String title,
    String? message,
    String initialText = '',
    String? labelText,
    String? hintText,
    String? helperText,
    String? prefixText,
    String? suffixText,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int? maxLength,
    int maxLines = 1,
    String? Function(String value)? validator,
    String confirmLabel = 'OK',
    String cancelLabel = 'Cancel',
  }) {
    return Get.dialog<String>(
      TextInputDialog(
        title: title,
        message: message,
        initialText: initialText,
        labelText: labelText,
        hintText: hintText,
        helperText: helperText,
        prefixText: prefixText,
        suffixText: suffixText,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        maxLength: maxLength,
        maxLines: maxLines,
        validator: validator,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
      ),
    );
  }

  final String title;
  final String? message;
  final String initialText;
  final String? labelText;
  final String? hintText;
  final String? helperText;
  final String? prefixText;
  final String? suffixText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final int maxLines;

  /// Returns an error to show under the field (the dialog stays open), or
  /// null to accept. Receives the trimmed text.
  final String? Function(String value)? validator;

  final String confirmLabel;
  final String cancelLabel;

  @override
  State<TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<TextInputDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.initialText,
  );
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _field.text.trim();
    final error = widget.validator?.call(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message != null) ...[
            Text(widget.message!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _field,
            autofocus: true,
            keyboardType: widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            maxLength: widget.maxLength,
            maxLines: widget.maxLines,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: widget.maxLines == 1 ? (_) => _submit() : null,
            decoration: InputDecoration(
              labelText: widget.labelText,
              hintText: widget.hintText,
              helperText: widget.helperText,
              helperMaxLines: 3,
              prefixText: widget.prefixText,
              suffixText: widget.suffixText,
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
