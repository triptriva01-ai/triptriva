import 'package:flutter/material.dart';

import '../../../data/models/payout.dart';
import '../../../widgets/partner/partner_theme.dart';

String _pct(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

/// How a statement entry's net payout was reached, one line each. Shared by
/// the partner's and the admin's statements. The guest pays commission and
/// GST on top of the partner's price, so only TCS comes off it; older
/// bookings had commission and GST deducted too.
class PayoutBreakdownLines extends StatelessWidget {
  const PayoutBreakdownLines({required this.breakdown, super.key});

  final PayoutBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final b = breakdown;
    final rows = <(String, String)>[
      if (b.commissionPaidByGuest) ...[
        ('Your price', formatRupees(b.bookingValue)),
        ('Commission & GST', 'paid by the guest'),
      ] else ...[
        ('Booking value', formatRupees(b.bookingValue)),
        (
          'Commission (${_pct(b.commissionPercent)}%)',
          formatRupees(-b.commission),
        ),
        (
          'GST on commission (${_pct(b.gstPercent)}%)',
          formatRupees(-b.gstOnCommission),
        ),
      ],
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
