import 'package:flutter/material.dart';

import '../../../data/models/payout.dart';
import '../../../widgets/partner/partner_theme.dart';

String _pct(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

/// Booking value − commission − GST on commission − TCS = net payout, one
/// line each, for a statement entry. Shared by the partner's and the admin's
/// statements.
class PayoutBreakdownLines extends StatelessWidget {
  const PayoutBreakdownLines({required this.breakdown, super.key});

  final PayoutBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final b = breakdown;
    final rows = <(String, String)>[
      ('Booking value', formatRupees(b.bookingValue)),
      (
        'Commission (${_pct(b.commissionPercent)}%)',
        formatRupees(-b.commission),
      ),
      (
        'GST on commission (${_pct(b.gstPercent)}%)',
        formatRupees(-b.gstOnCommission),
      ),
      if (b.tcsPending)
        ('TCS', 'once GST details are given')
      else if (b.gstRegistered == true)
        ('TCS (${_pct(b.tcsPercent)}%)', formatRupees(-b.tcs))
      else
        ('TCS', 'none — not GST-registered'),
      ('Net payout', formatRupees(b.netPayout)),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: PartnerPalette.hairline.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].$1,
                      style: i == rows.length - 1
                          ? const TextStyle(
                              color: PartnerPalette.heading,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            )
                          : PartnerStyle.cardMeta,
                    ),
                  ),
                  Text(
                    rows[i].$2,
                    style: i == rows.length - 1
                        ? const TextStyle(
                            color: PartnerPalette.heading,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          )
                        : PartnerStyle.cardMeta,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
