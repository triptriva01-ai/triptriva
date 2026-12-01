import 'package:flutter/material.dart';

import 'partner_theme.dart';

/// "triptriva" with a gradient PARTNER tag under it — the partner app's
/// logo on its login and welcome screens.
class PartnerWordmark extends StatelessWidget {
  const PartnerWordmark({this.fontSize = 36, super.key});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(
                text: 'trip',
                style: TextStyle(fontWeight: FontWeight.w400),
              ),
              TextSpan(
                text: 'triva',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            color: const Color(0xFF1F777F),
            fontSize: fontSize,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        const PartnerTag(),
      ],
    );
  }
}

/// The small gradient "PARTNER" pill.
class PartnerTag extends StatelessWidget {
  const PartnerTag({super.key});

  static const label = 'PARTNER';

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: PartnerGradients.prime,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            color: PartnerPalette.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
