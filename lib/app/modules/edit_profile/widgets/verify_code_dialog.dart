import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../constants/edit_profile_constants.dart';

/// Asks for the 6-digit code sent to a new email or phone.
///
/// Returns the code, or null when the user cancels.
Future<String?> showVerifyCodeDialog({required String destination}) {
  return Get.dialog<String>(
    _VerifyCodeDialog(destination: destination),
    barrierDismissible: false,
  );
}

class _VerifyCodeDialog extends StatefulWidget {
  const _VerifyCodeDialog({required this.destination});

  final String destination;

  @override
  State<_VerifyCodeDialog> createState() => _VerifyCodeDialogState();
}

class _VerifyCodeDialogState extends State<_VerifyCodeDialog> {
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _code.text.trim();
    if (code.length == 6) Get.back(result: code);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(EditProfileStrings.verifyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(EditProfileStrings.verifyMessage(widget.destination)),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              hintText: EditProfileStrings.verifyHint,
              counterText: '',
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text(EditProfileStrings.cancel),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text(EditProfileStrings.confirm),
        ),
      ],
    );
  }
}
