import 'package:flutter/material.dart';

import '../../data/models/gst.dart';
import 'partner_fields.dart';
import 'partner_theme.dart';

/// "Are you registered under GST?" — Yes / No, and for Yes the GSTIN and
/// the state it's registered in. The host keeps the state; this only draws
/// it. Used by the onboarding wizard and the Payouts screen.
class GstRegistrationFields extends StatelessWidget {
  const GstRegistrationFields({
    required this.registered,
    required this.onRegisteredChanged,
    required this.gstin,
    required this.onGstinChanged,
    required this.stateCode,
    required this.onStateChanged,
    this.error = '',
    super.key,
  });

  /// Null until answered.
  final bool? registered;
  final ValueChanged<bool> onRegisteredChanged;
  final TextEditingController gstin;
  final VoidCallback onGstinChanged;
  final String? stateCode;
  final ValueChanged<String?> onStateChanged;
  final String error;

  static const tcsNotice =
      'If you are registered, TripTriva collects TCS (tax collected at '
      'source) under GST from your payouts and files it against your GSTIN, '
      'so you can claim it back in your GST returns.';

  @override
  Widget build(BuildContext context) {
    final states = gstStates.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: PartnerOptionCard(
                label: 'Yes',
                icon: Icons.receipt_long_outlined,
                axis: Axis.vertical,
                height: 110,
                selected: registered == true,
                onTap: () => onRegisteredChanged(true),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: PartnerOptionCard(
                label: 'No',
                icon: Icons.do_not_disturb_alt_outlined,
                axis: Axis.vertical,
                height: 110,
                selected: registered == false,
                onTap: () => onRegisteredChanged(false),
              ),
            ),
          ],
        ),
        if (registered == true) ...[
          const SizedBox(height: 20),
          PartnerTextField(
            hint: '32ABCDE1234F1Z5',
            label: 'GSTIN',
            controller: gstin,
            maxLength: 15,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => onGstinChanged(),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            decoration: PartnerDecoration.field(),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: stateCode,
                hint: const Text(
                  'State of GST registration',
                  style: PartnerStyle.fieldLabel,
                ),
                style: PartnerStyle.fieldValue,
                items: [
                  for (final state in states)
                    DropdownMenuItem(
                      value: state.key,
                      child: Text(state.value),
                    ),
                ],
                onChanged: onStateChanged,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          tcsNotice,
          style: TextStyle(
            color: PartnerPalette.bodyDark,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        if (error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            error,
            style: const TextStyle(color: PartnerPalette.danger, fontSize: 14),
          ),
        ],
      ],
    );
  }
}
