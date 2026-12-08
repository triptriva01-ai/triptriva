import 'package:flutter/material.dart';

import '../constants/sign_in_constants.dart';
import '../controllers/sign_in_controller.dart';

/// Single field accepting either a phone number or an email address.
///
/// The field owns its TextEditingController, so it is disposed together with
/// the widget. When the controller lived in [SignInController], GetX deleted
/// it (and disposed the text controller) as soon as the route was replaced,
/// while the page was still on screen animating out, and every frame of that
/// animation threw "A TextEditingController was used after being disposed".
class IdentifierField extends StatefulWidget {
  const IdentifierField({required this.controller, super.key});

  final SignInController controller;

  @override
  State<IdentifierField> createState() => _IdentifierFieldState();
}

class _IdentifierFieldState extends State<IdentifierField> {
  late final TextEditingController _text =
      TextEditingController(text: widget.controller.identifier.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: SignInSizes.fieldHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: SignInSizes.fieldHorizontalPadding,
      ),
      decoration: BoxDecoration(
        color: SignInPalette.white,
        border: Border.all(color: SignInPalette.fieldBorder),
        borderRadius: BorderRadius.circular(SignInSizes.fieldRadius),
      ),
      child: Center(
        child: TextField(
          controller: _text,
          onChanged: widget.controller.onIdentifierChanged,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => widget.controller.submit(),
          style: SignInStyle.input,
          cursorColor: SignInPalette.green,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: SignInStrings.identifierHint,
            hintStyle: SignInStyle.hint,
          ),
        ),
      ),
    );
  }
}
