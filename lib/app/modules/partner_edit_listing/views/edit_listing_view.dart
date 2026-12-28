import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/constants/api_endpoints.dart';
import '../../../widgets/partner/partner_fields.dart';
import '../../../widgets/partner/partner_page_header.dart';
import '../../../widgets/partner/partner_primary_button.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../../partner_onboarding/controllers/partner_onboarding_controller.dart';
import '../controllers/edit_listing_controller.dart';

/// My Business → a business: every detail of it, editable on one page.
class EditListingView extends GetView<EditListingController> {
  const EditListingView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.leave();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFD0D0D0),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              PartnerPageHeader(
                title: EditListingStrings.title,
                onBack: controller.leave,
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: PartnerDecoration.sheet,
                  child: Column(
                    children: [
                      Expanded(child: _Form(controller: controller)),
                      _SaveBar(controller: controller),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.controller});

  final EditListingController controller;

  @override
  Widget build(BuildContext context) {
    final listing = controller.listing;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        PartnerSizes.pagePadding,
        28,
        PartnerSizes.pagePadding,
        24,
      ),
      children: [
        _StatusNote(
          live: listing.isActive,
          rejectionReason: listing.isRejected ? listing.rejectionReason : null,
        ),
        const _Section(EditListingStrings.photos),
        Text(EditListingStrings.photosHint, style: PartnerStyle.rowCaption),
        const SizedBox(height: 12),
        _Photos(controller: controller),

        const _Section(EditListingStrings.about),
        PartnerTextField(
          label: EditListingStrings.name,
          hint: EditListingStrings.name,
          controller: controller.title,
          maxLength: 120,
        ),
        const SizedBox(height: 12),
        PartnerTextField(
          label: EditListingStrings.description,
          hint: EditListingStrings.descriptionHint,
          controller: controller.description,
          maxLines: 5,
          maxLength: 5000,
        ),
        const SizedBox(height: 16),
        Obx(
          () => Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (value, label) in EditListingController.types)
                _Choice(
                  label: label,
                  selected: controller.type.value == value,
                  onTap: () => controller.selectType(value),
                ),
            ],
          ),
        ),
        Obx(
          // With slots, each slot decides its own GST; the switch is only
          // for houseboats booked as a whole day.
          () =>
              controller.type.value != 'houseboat' ||
                  controller.slots.isNotEmpty
              ? const SizedBox.shrink()
              : SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(EditListingStrings.overnightStay),
                  subtitle: const Text(EditListingStrings.overnightStayHint),
                  value: controller.overnightStay.value,
                  onChanged: (v) => controller.overnightStay.value = v,
                ),
        ),

        const _Section(EditListingStrings.location),
        PartnerTextField(
          label: EditListingStrings.address,
          hint: EditListingStrings.address,
          controller: controller.address,
        ),
        const SizedBox(height: 12),
        PartnerTextField(
          label: EditListingStrings.city,
          hint: EditListingStrings.city,
          controller: controller.city,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: PartnerTextField(
                label: EditListingStrings.state,
                hint: EditListingStrings.state,
                controller: controller.state,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PartnerTextField(
                label: EditListingStrings.pincode,
                hint: EditListingStrings.pincode,
                controller: controller.pincode,
                keyboardType: TextInputType.number,
                maxLength: 6,
              ),
            ),
          ],
        ),

        const _Section(EditListingStrings.capacity),
        for (final (label, counter, min) in [
          (EditListingStrings.guests, controller.guests, 1),
          (EditListingStrings.bedrooms, controller.bedrooms, 0),
          (EditListingStrings.beds, controller.beds, 0),
          (EditListingStrings.bathrooms, controller.bathrooms, 0),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Obx(
              () => PartnerCounterRow(
                label: label,
                value: counter.value,
                onDecrement: counter.value > min
                    ? () => controller.adjust(counter, -1, min: min)
                    : null,
                onIncrement: () => controller.adjust(counter, 1, min: min),
              ),
            ),
          ),

        const _Section(EditListingStrings.facilities),
        Obx(
          () => Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final facility in controller.facilityChoices)
                _Choice(
                  label: facility,
                  selected: controller.facilities.contains(facility),
                  onTap: () => controller.toggleFacility(facility),
                ),
            ],
          ),
        ),

        Obx(
          () => controller.type.value != 'houseboat'
              ? const SizedBox.shrink()
              : _SlotsEditor(controller: controller),
        ),

        const _Section(EditListingStrings.priceAndTimes),
        _PriceField(controller: controller.price),
        const SizedBox(height: 12),
        Obx(
          () => Row(
            children: [
              Expanded(
                child: _TimeTile(
                  label: EditListingStrings.checkIn,
                  value: controller.checkIn.value,
                  onTap: () => controller.pickTime(checkInTime: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeTile(
                  label: EditListingStrings.checkOut,
                  value: controller.checkOut.value,
                  onTap: () => controller.pickTime(checkInTime: false),
                ),
              ),
            ],
          ),
        ),

        const _Section(EditListingStrings.cancellation),
        Obx(
          () => Column(
            children: [
              for (final option in PartnerCancellationPolicy.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _PolicyTile(
                    policy: option,
                    selected: controller.policy.value == option.name,
                    onTap: () => controller.selectPolicy(option),
                  ),
                ),
            ],
          ),
        ),

        const _Section(EditListingStrings.rules),
        Obx(
          () => Column(
            children: [
              for (final (index, rule) in controller.rules.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.check_circle_outline, size: 20),
                  title: Text(rule, style: PartnerStyle.rowLabel),
                  trailing: IconButton(
                    tooltip: EditListingStrings.removeRule,
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => controller.removeRule(index),
                  ),
                ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: PartnerTextField(
                hint: EditListingStrings.ruleHint,
                controller: controller.ruleDraft,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: EditListingStrings.addRule,
              onPressed: controller.addRule,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }
}

/// Houseboat slots: Day Trip, Overnight, Night Stay — what guests pick from.
class _SlotsEditor extends StatelessWidget {
  const _SlotsEditor({required this.controller});

  final EditListingController controller;

  @override
  Widget build(BuildContext context) {
    final slots = controller.slots;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Section(EditListingStrings.slots),
        const Text(
          EditListingStrings.slotsHint,
          style: PartnerStyle.rowCaption,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < slots.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SlotRow(
              name: EditListingController.slotName(slots[i]),
              range: EditListingController.slotRange(slots[i]),
              onEdit: () => controller.editSlot(i),
              onRemove: () => controller.removeSlot(i),
            ),
          ),
        if (slots.length < EditListingController.maxSlots)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: controller.addSlot,
              icon: const Icon(Icons.add),
              label: const Text(EditListingStrings.addSlot),
            ),
          ),
      ],
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.name,
    required this.range,
    required this.onEdit,
    required this.onRemove,
  });

  final String name;
  final String range;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$name, $range',
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.only(left: 20, right: 4),
          decoration: PartnerDecoration.field(),
          child: Row(
            children: [
              Text(name, style: PartnerStyle.fieldValue),
              Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: PartnerPalette.muted,
              ),
              Expanded(child: Text(range, style: PartnerStyle.fieldValue)),
              IconButton(
                tooltip: EditListingStrings.removeSlot,
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 12),
      child: Text(title, style: PartnerStyle.cardTitle),
    );
  }
}

/// Says what saving does to this business.
class _StatusNote extends StatelessWidget {
  const _StatusNote({required this.live, this.rejectionReason});

  final bool live;
  final String? rejectionReason;

  @override
  Widget build(BuildContext context) {
    final rejected = rejectionReason != null;
    final (icon, color, background, message) = live
        ? (
            Icons.public,
            PartnerPalette.positive,
            const Color(0xFFE8F5EC),
            EditListingStrings.liveNote,
          )
        : rejected
        ? (
            Icons.error_outline,
            PartnerPalette.danger,
            const Color(0xFFFDECEC),
            EditListingStrings.rejectedNote(rejectionReason!),
          )
        : (
            Icons.hourglass_top,
            const Color(0xFF8A5A00),
            const Color(0xFFFFF4E0),
            EditListingStrings.reviewNote,
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: PartnerPalette.bodyDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Photos extends StatelessWidget {
  const _Photos({required this.controller});

  final EditListingController controller;

  static const _size = 104.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _size,
      child: Obx(
        () => ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: controller.photos.length + 1,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            if (index == controller.photos.length) {
              return _AddPhotoTile(size: _size, onTap: controller.addPhotos);
            }
            final photo = controller.photos[index];
            final image = photo.path != null
                ? Image.file(File(photo.path!), fit: BoxFit.cover)
                : Image.network(
                    ApiConfig.mediaUrl(photo.url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: Color(0xFFEDEDED),
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  );
            return GestureDetector(
              onTap: () => controller.makeCover(index),
              child: SizedBox.square(
                dimension: _size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: image,
                    ),
                    if (index == 0)
                      const Positioned(
                        left: 6,
                        bottom: 6,
                        child: _Badge(EditListingStrings.cover),
                      ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: IconButton(
                        tooltip: EditListingStrings.removePhoto,
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                        ),
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.white,
                        ),
                        onPressed: () => controller.removePhoto(index),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.size, required this.onTap});

  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: EditListingStrings.addPhotos,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: PartnerPalette.border),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined, color: PartnerPalette.body),
              SizedBox(height: 6),
              Text(
                EditListingStrings.add,
                style: TextStyle(fontSize: 12, color: PartnerPalette.body),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: PartnerGradients.prime,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// A rounded pill that is outlined, or filled with the brand gradient when on.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected ? PartnerGradients.prime : null,
            borderRadius: BorderRadius.circular(30),
            border: selected ? null : Border.all(color: PartnerPalette.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : PartnerPalette.bodyDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceField extends StatelessWidget {
  const _PriceField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: PartnerDecoration.field(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            EditListingStrings.basePrice,
            style: TextStyle(
              color: PartnerPalette.muted,
              fontSize: 13,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            style: PartnerStyle.fieldValue,
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              prefixText: '₹ ',
              hintText: '0',
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;

  /// "14:30" → "2:30 PM".
  static String _format(String value) {
    final parts = value.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? parts[1] : '00';
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final twelve = hour % 12 == 0 ? 12 : hour % 12;
    return '$twelve:$minute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: PartnerDecoration.field(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: PartnerPalette.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value == null ? EditListingStrings.notSet : _format(value!),
                style: PartnerStyle.fieldValue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyTile extends StatelessWidget {
  const _PolicyTile({
    required this.policy,
    required this.selected,
    required this.onTap,
  });

  final PartnerCancellationPolicy policy;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final summary = policy.tiers
        .take(3)
        .map((tier) => '${tier.$1}: ${tier.$2}%')
        .join(' · ');
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? PartnerPalette.green : PartnerPalette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? PartnerPalette.green : PartnerPalette.muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(policy.title, style: PartnerStyle.rowLabel),
                    const SizedBox(height: 4),
                    Text('$summary refunded', style: PartnerStyle.rowCaption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.controller});

  final EditListingController controller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: PartnerPalette.white,
        border: Border(top: BorderSide(color: PartnerPalette.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            PartnerSizes.pagePadding,
            12,
            PartnerSizes.pagePadding,
            12,
          ),
          child: Obx(
            () => PartnerPrimaryButton(
              label: controller.isLive
                  ? EditListingStrings.save
                  : EditListingStrings.saveAndResubmit,
              onPressed: controller.isSaving.value ? null : controller.save,
              height: 50,
              expand: true,
            ),
          ),
        ),
      ),
    );
  }
}

abstract final class EditListingStrings {
  static const title = 'Edit business';
  static const overnightStay = 'Guests stay overnight';
  static const overnightStayHint =
      'Turn off for day cruises. This decides the GST on your bookings.';
  static const photos = 'Photos';
  static const photosHint =
      'Tap a photo to make it the cover. The cover is what guests see first.';
  static const add = 'Add';
  static const addPhotos = 'Add photos';
  static const removePhoto = 'Remove photo';
  static const cover = 'Cover';
  static const about = 'About the business';
  static const name = 'Business name';
  static const description = 'Description';
  static const descriptionHint = 'What makes it special?';
  static const location = 'Location';
  static const address = 'Address';
  static const city = 'City';
  static const state = 'State';
  static const pincode = 'PIN code';
  static const capacity = 'Guests and rooms';
  static const guests = 'Guests';
  static const bedrooms = 'Bedrooms';
  static const beds = 'Beds';
  static const bathrooms = 'Bathrooms';
  static const facilities = 'Facilities';
  static const slots = 'Slots';
  static const slotsHint =
      'Guests pick one of these when they book. A slot that ends the next '
      'morning (Overnight, Night Stay) is taxed as a stay; a Day Trip is not. '
      'Tap a slot to change its times.';
  static const addSlot = 'Add slot';
  static const removeSlot = 'Remove slot';
  static const priceAndTimes = 'Price and timing';
  static const basePrice = 'Base price';
  static const checkIn = 'Check-in';
  static const checkOut = 'Check-out';
  static const notSet = 'Not set';
  static const cancellation = 'Cancellation policy';
  static const rules = 'House rules';
  static const ruleHint = 'Add a rule, e.g. No smoking';
  static const addRule = 'Add rule';
  static const removeRule = 'Remove rule';
  static const save = 'Save changes';
  static const saveAndResubmit = 'Save and send for review';
  static const liveNote =
      'This business is live. Saved changes show to guests straight away.';
  static const reviewNote =
      'This business is in review. Saving sends the updated details for '
      'review.';
  static String rejectedNote(String reason) =>
      'Not approved: $reason\nFix the details below and save to send it for '
      'review again.';
}
