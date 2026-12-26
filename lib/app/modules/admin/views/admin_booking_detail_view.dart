import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/constants/api_endpoints.dart';
import '../../../data/models/admin_booking_detail.dart';
import '../../../data/models/payout.dart';
import '../../partner_payouts/widgets/payout_breakdown.dart';
import '../constants/admin_constants.dart';
import '../controllers/admin_booking_detail_controller.dart';
import '../widgets/admin_shell.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _day(DateTime? d) =>
    d == null ? '' : '${d.day} ${_months[d.month - 1]} ${d.year}';

String _dayTime(DateTime? d) {
  if (d == null) return '';
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '${_day(d)}, $hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
}

String _title(String text) => text.isEmpty
    ? text
    : text
          .split(RegExp(r'[_\s]+'))
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');

/// Admin — one booking in full: the trip, the guest, how it was paid and
/// refunded, and what the partner is owed for it.
class AdminBookingDetailView extends GetView<AdminBookingDetailController> {
  const AdminBookingDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: 'Booking',
        currentIndex: controller.currentTab.value,
        onTabSelected: controller.onTabSelected,
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AdminSizes.pagePadding,
              8,
              AdminSizes.pagePadding,
              AdminSizes.listBottomPadding,
            ),
            children: [
              Obx(() {
                final booking = controller.booking.value;
                if (booking == null) {
                  if (controller.isLoading.value) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final error = controller.errorMessage.value;
                  return Text(
                    error.isNotEmpty
                        ? error
                        : 'This booking could not be found.',
                    style: AdminStyle.cardMeta,
                  );
                }
                return _Body(booking: booking, controller: controller);
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.booking, required this.controller});

  final AdminBookingDetail booking;
  final AdminBookingDetailController controller;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final slot = [
      b.slotStart,
      b.slotEnd,
    ].where((s) => s.isNotEmpty).join(' – ');
    final people = b.pax == 1 ? '1 guest' : '${b.pax} guests';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(booking: b),
        const SizedBox(height: AdminSizes.listGap),

        _Section(
          title: 'Trip',
          children: [
            if (b.nights > 1) ...[
              _Line('Check-in', _day(b.date)),
              _Line('Check-out', _day(b.checkOutDate)),
              _Line('Nights', '${b.nights}'),
            ] else
              _Line('Date', _day(b.date)),
            _Line('Time', slot),
            _Line('Guests', b.pax > 0 ? people : ''),
            if (b.units > 1) _Line('Rooms / seats', '${b.units}'),
            _Line('Booked on', _dayTime(b.createdAt)),
            _Line(
              'Booked through',
              b.isWalkIn ? 'Walk-in, recorded by the partner' : 'TripTriva app',
            ),
            _Line('Checked in', _dayTime(b.checkedInAt)),
            _Line('Booking ID', b.id, copy: true),
          ],
        ),
        const SizedBox(height: AdminSizes.listGap),

        _Section(
          title: 'Guest',
          children: [
            _Line('Name', b.guest.name),
            _Line('Email', b.guest.email, copy: true),
            _Line('Phone', b.guest.phone, copy: true),
          ],
        ),
        const SizedBox(height: AdminSizes.listGap),

        _Section(
          title: 'Price',
          children: [
            if (b.quantity > 0 && b.unitPrice > 0)
              _Line(
                '${formatRupees(b.unitPrice)} × ${b.quantity}'
                '${b.priceUnit.isEmpty ? '' : ' ${b.priceUnit.replaceAll('_', ' ')}'}',
                formatRupees(b.basePrice),
              ),
            if (b.listingDiscount > 0)
              _Line('Listing discount', '− ${formatRupees(b.listingDiscount)}'),
            if (b.serviceFeeGst > 0)
              _Line('GST on commission', formatRupees(b.serviceFeeGst)),
            if (b.stayGst > 0)
              _Line('GST on stay', formatRupees(b.stayGst)),
            if (b.bookingFee > 0)
              _Line('Booking fee', formatRupees(b.bookingFee)),
            if (b.couponDiscount > 0)
              _Line(
                b.couponCode.isEmpty ? 'Coupon' : 'Coupon ${b.couponCode}',
                '− ${formatRupees(b.couponDiscount)}',
              ),
            _Line('Total', formatRupees(b.finalAmount), strong: true),
            if (b.serviceFee > 0)
              _Line('Includes commission', formatRupees(b.serviceFee)),
          ],
        ),
        const SizedBox(height: AdminSizes.listGap),

        _Section(
          title: 'Payment',
          children: [
            if (b.paidAt == null)
              const _Note('Not paid.')
            else ...[
              _Line('Paid', formatRupees(b.amountPaid)),
              _Line('Paid on', _dayTime(b.paidAt)),
              _Line(
                'Paid with',
                [
                  _title(b.paymentProvider),
                  b.paymentMethod.toUpperCase(),
                ].where((s) => s.isNotEmpty).join(' · '),
              ),
              _Line('Payment ID', b.transactionId, copy: true),
            ],
          ],
        ),

        if (b.isCancelled) ...[
          const SizedBox(height: AdminSizes.listGap),
          _Section(
            title: 'Cancellation',
            children: [
              _Line('Cancelled on', _dayTime(b.cancelledAt)),
              _Line('Reason', b.cancelReason),
              _Line('Policy', _title(b.cancelPolicy)),
              _Line(
                'Refund',
                b.refundAmount > 0
                    ? '${formatRupees(b.refundAmount)} (${b.refundPercent}%)'
                    : 'None',
              ),
              if (b.refundAmount > 0)
                _Line(
                  'Refund status',
                  b.refundStatus == 'processed'
                      ? 'Paid back ${_day(b.refundedAt)}'.trim()
                      : 'Still owed to the guest',
                ),
              if (b.refundStatus == 'pending') ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: controller.openRefunds,
                  child: const Text('Go to Refunds to process'),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: AdminSizes.listGap),

        _Section(
          title: 'Revenue',
          children: [
            _Line('Guest paid', formatRupees(b.amountPaid)),
            if (b.refundAmount > 0)
              _Line('Refunded', '− ${formatRupees(b.refundAmount)}'),
            _Line('Counted as income', formatRupees(b.netAmount), strong: true),
          ],
        ),
        const SizedBox(height: AdminSizes.listGap),

        _PartnerSection(booking: b, controller: controller),
      ],
    );
  }
}

/// Photo, listing name, place, and the booking's status.
class _Header extends StatelessWidget {
  const _Header({required this.booking});

  final AdminBookingDetail booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final image = ApiConfig.mediaUrl(b.coverImage);
    final place = [
      _title(b.listingType),
      b.city,
    ].where((s) => s.isNotEmpty).join(' · ');

    return AdminCard(
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (image.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AdminSizes.cardRadius),
              ),
              child: AspectRatio(
                aspectRatio: 16 / 8,
                child: Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: AdminPalette.washTop),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AdminSizes.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusChip(status: b.status),
                const SizedBox(height: 10),
                Text(
                  b.listingTitle.isEmpty ? 'Booking' : b.listingTitle,
                  style: AdminStyle.cardTitle.copyWith(fontSize: 18),
                ),
                if (place.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(place, style: AdminStyle.cardMeta),
                ],
                const SizedBox(height: 12),
                Text(
                  formatRupees(b.amountPaid > 0 ? b.amountPaid : b.finalAmount),
                  style: AdminStyle.statValue,
                ),
                Text(
                  b.amountPaid > 0 ? 'paid by the guest' : 'not paid yet',
                  style: AdminStyle.cardMeta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'confirmed' => ('Confirmed', AdminPalette.green),
      'completed' => ('Completed', AdminPalette.blueDark),
      'cancelled' => ('Cancelled', AdminPalette.trendDown),
      'expired' => ('Expired', AdminPalette.muted),
      'pending_payment' => ('Awaiting payment', const Color(0xFFB7791F)),
      _ => (_title(status), AdminPalette.muted),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AdminStyle.cardMeta.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Who the listing belongs to and what they are owed for this booking.
class _PartnerSection extends StatelessWidget {
  const _PartnerSection({required this.booking, required this.controller});

  final AdminBookingDetail booking;
  final AdminBookingDetailController controller;

  @override
  Widget build(BuildContext context) {
    final partner = booking.partner;
    final payouts = booking.payouts;
    final owed = payouts
        .where((e) => !e.isCancelled)
        .fold<double>(0, (sum, e) => sum + e.amount);

    return _Section(
      title: 'Partner payout',
      children: [
        if (partner == null)
          const _Note('No partner on record for this booking.')
        else ...[
          _Line('Partner', partner.name),
          _Line('Email', partner.email, copy: true),
          _Line('Phone', partner.phone, copy: true),
        ],
        const SizedBox(height: 6),
        if (payouts.isEmpty)
          _Note(
            booking.isWalkIn
                ? 'Walk-ins are paid at the venue, so TripTriva owes nothing.'
                : booking.paidAt == null
                ? 'Nothing owed until the guest pays.'
                : 'No payout entries for this booking.',
          )
        else ...[
          for (final entry in payouts) _PayoutRow(entry: entry),
          const Divider(height: 20),
          _Line('Partner gets in total', formatRupees(owed), strong: true),
        ],
        if (partner != null && partner.id.isNotEmpty) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: controller.openPartnerStatement,
            child: const Text("Open partner's statement"),
          ),
        ],
      ],
    );
  }
}

class _PayoutRow extends StatelessWidget {
  const _PayoutRow({required this.entry});

  final PayoutEntry entry;

  @override
  Widget build(BuildContext context) {
    final when = entry.isPaid
        ? 'Paid ${_day(entry.paidAt)}'
        : entry.isCancelled
        ? 'Cancelled'
        : '${entry.statusLabel} · ${_day(entry.dueAt)}';

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.kindLabel, style: AdminStyle.cardOwner),
                    Text(when, style: AdminStyle.cardMeta),
                  ],
                ),
              ),
              Text(
                formatRupees(entry.amount),
                style: AdminStyle.cardOwner.copyWith(
                  decoration: entry.isCancelled
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ],
          ),
          if (entry.breakdown != null)
            PayoutBreakdownLines(breakdown: entry.breakdown!),
          if (entry.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(entry.note, style: AdminStyle.cardMeta),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AdminStyle.cardTitle),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: AdminStyle.cardMeta);
}

/// "Label ........ value", hidden when there is no value.
class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.copy = false, this.strong = false});

  final String label;
  final String value;
  final bool copy;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    final style = strong
        ? AdminStyle.cardOwner.copyWith(fontWeight: FontWeight.w700)
        : AdminStyle.cardOwner;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: strong
                  ? AdminStyle.cardMeta.copyWith(fontWeight: FontWeight.w700)
                  : AdminStyle.cardMeta,
            ),
          ),
          Expanded(
            child: Text(value, style: style, textAlign: TextAlign.right),
          ),
          if (copy)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                Get.snackbar(
                  'Copied',
                  value,
                  duration: AdminDurations.snackbar,
                  snackPosition: SnackPosition.BOTTOM,
                );
              },
              child: const Padding(
                padding: EdgeInsets.only(left: 8, top: 2),
                child: Icon(Icons.copy, size: 14, color: AdminPalette.muted),
              ),
            ),
        ],
      ),
    );
  }
}
