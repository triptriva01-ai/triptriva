import 'dart:convert';
import '../../../theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/models/partner_activity.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/media_service.dart';
import '../../../data/services/partner_service.dart';
import '../../../widgets/trip_loader.dart';
import '../../partner_onboarding/controllers/partner_onboarding_controller.dart';
import '../../../utils/dispose_later.dart';

/// One photo on the edit screen: already on the server ([url], as the server
/// stores it) or just picked from the phone ([path], uploaded on save).
class ListingPhoto {
  const ListingPhoto.saved(String this.url) : path = null;
  const ListingPhoto.picked(String this.path) : url = null;

  final String? url;
  final String? path;
}

/// Edits one of the partner's businesses — everything the listing wizard
/// asked for, on one page — and saves it with
/// `PUT /api/partners/me/listings/{id}`.
///
/// A live business stays live; one in review or rejected goes (back) into
/// review, which the screen says before saving.
class EditListingController extends GetxController {
  final PartnerService _partnerService = Get.find<PartnerService>();

  late final PartnerActivity listing;

  static const types = [
    ('stay', 'Stay'),
    ('houseboat', 'House Boat'),
    ('adventure', 'Adventure'),
  ];

  /// The wizard's facility choices, plus any the business already has.
  late final List<String> facilityChoices;

  final type = 'stay'.obs;

  /// Houseboats: guests stay the night on board (true) or it's a day cruise.
  /// Decides the GST: stay GST, or GST on the commission only.
  final overnightStay = true.obs;
  final title = TextEditingController();
  final description = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final pincode = TextEditingController();
  final price = TextEditingController();
  final ruleDraft = TextEditingController();

  final guests = 1.obs;
  final bedrooms = 0.obs;
  final beds = 0.obs;
  final bathrooms = 0.obs;

  final photos = <ListingPhoto>[].obs;
  final facilities = <String>{}.obs;
  final rules = <String>[].obs;
  final checkIn = RxnString();
  final checkOut = RxnString();

  /// flexible / moderate (or an older listing's "strict", kept unless changed).
  final policy = RxnString();

  final isSaving = false.obs;

  /// What was loaded, to tell whether leaving would lose changes.
  late final String _initial;

  bool get isLive => listing.isActive;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    listing = args is PartnerActivity
        ? args
        : const PartnerActivity(id: '', name: '');
    _load(listing.raw);
    _initial = jsonEncode(_payload(_savedUrls()));
  }

  void _load(Map<String, dynamic> d) {
    String text(String key) => d[key] is String ? (d[key] as String) : '';
    int count(String key, int fallback) =>
        d[key] is num ? (d[key] as num).toInt() : fallback;
    List<String> strings(String key) => d[key] is List
        ? (d[key] as List).whereType<String>().toList()
        : const <String>[];

    final savedType = text('type').toLowerCase();
    type.value = types.any((t) => t.$1 == savedType) ? savedType : 'stay';
    final overnight = d['overnightStay'];
    overnightStay.value = overnight is bool ? overnight : true;
    title.text = text('title');
    description.text = text('description');
    address.text = text('address');
    city.text = text('city');
    state.text = text('state');
    pincode.text = text('pincode');
    final base = d['basePrice'];
    price.text = base is num
        ? (base == base.roundToDouble()
              ? base.toInt().toString()
              : base.toString())
        : '';
    guests.value = count('maxGuests', 1);
    bedrooms.value = count('bedrooms', 0);
    beds.value = count('beds', 0);
    bathrooms.value = count('bathrooms', 0);

    final images = strings('images');
    final cover = text('coverImage');
    photos.assignAll([
      if (cover.isNotEmpty && !images.contains(cover))
        ListingPhoto.saved(cover),
      for (final url in images) ListingPhoto.saved(url),
    ]);

    final amenities = strings('amenities');
    facilities.assignAll(amenities);
    facilityChoices = {
      ...PartnerOnboardingController.essentialFacilities,
      ...PartnerOnboardingController.foodFacilities,
      ...amenities,
    }.toList();

    rules.assignAll(strings('houseRules'));
    checkIn.value = text('checkInTime').isEmpty ? null : text('checkInTime');
    checkOut.value = text('checkOutTime').isEmpty ? null : text('checkOutTime');
    final savedPolicy = text('cancellationPolicy').toLowerCase();
    policy.value = savedPolicy.isEmpty ? null : savedPolicy;
  }

  @override
  void onClose() {
    disposeLater([
      title,
      description,
      address,
      city,
      state,
      pincode,
      price,
      ruleDraft,
    ]);
    super.onClose();
  }

  // ── Edits ───────────────────────────────────────────────────────────

  void selectType(String value) => type.value = value;

  void adjust(RxInt counter, int delta, {int min = 0, int max = 50}) =>
      counter.value = (counter.value + delta).clamp(min, max);

  void toggleFacility(String facility) {
    if (!facilities.remove(facility)) facilities.add(facility);
  }

  void addRule() {
    final rule = ruleDraft.text.trim();
    if (rule.isEmpty) return;
    rules.add(rule);
    ruleDraft.clear();
  }

  void removeRule(int index) => rules.removeAt(index);

  void selectPolicy(PartnerCancellationPolicy value) =>
      policy.value = value.name;

  Future<void> addPhotos() async {
    try {
      final picked = await ImagePicker().pickMultiImage(
        imageQuality: 85,
        maxWidth: 2000,
      );
      photos.addAll(picked.map((file) => ListingPhoto.picked(file.path)));
    } catch (error) {
      Get.log('Picking listing photos failed: $error');
    }
  }

  void removePhoto(int index) => photos.removeAt(index);

  /// Moves a photo to the front: the first one is the cover.
  void makeCover(int index) {
    if (index == 0) return;
    photos.insert(0, photos.removeAt(index));
  }

  Future<void> pickTime({required bool checkInTime}) async {
    final context = Get.context;
    if (context == null) return;
    final current = checkInTime ? checkIn.value : checkOut.value;
    final parts = current?.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: parts != null && parts.length == 2
          ? TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 12,
              minute: int.tryParse(parts[1]) ?? 0,
            )
          : const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked == null) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    if (checkInTime) {
      checkIn.value = value;
    } else {
      checkOut.value = value;
    }
  }

  // ── Save ────────────────────────────────────────────────────────────

  /// Same rules as the listing wizard and the server.
  String? _validate() {
    if (title.text.trim().length < 5) {
      return 'The business name needs at least 5 characters.';
    }
    if (description.text.trim().length < 20) {
      return 'The description needs at least 20 characters.';
    }
    if (city.text.trim().length < 2) return 'Enter the city.';
    if (state.text.trim().isEmpty) return 'Enter the state.';
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pincode.text.trim())) {
      return 'Enter a 6-digit PIN code.';
    }
    final amount = double.tryParse(price.text.trim());
    if (amount == null || amount <= 0) return 'Enter a price above ₹0.';
    if (photos.isEmpty) return 'Add at least one photo.';
    return null;
  }

  List<String> _savedUrls() => [
    for (final photo in photos)
      if (photo.url != null) photo.url!,
  ];

  Map<String, dynamic> _payload(List<String> imageUrls) => {
    'type': type.value,
    if (type.value == 'houseboat') 'overnightStay': overnightStay.value,
    'title': title.text.trim(),
    'description': description.text.trim(),
    'address': address.text.trim(),
    'city': city.text.trim(),
    'state': state.text.trim(),
    'pincode': pincode.text.trim(),
    'basePrice': double.tryParse(price.text.trim()) ?? 0,
    'maxGuests': guests.value,
    'bedrooms': bedrooms.value,
    'beds': beds.value,
    'bathrooms': bathrooms.value,
    if (imageUrls.isNotEmpty) 'coverImage': imageUrls.first,
    'images': imageUrls,
    'amenities': facilities.toList(),
    'houseRules': rules.toList(),
    'checkInTime': ?checkIn.value,
    'checkOutTime': ?checkOut.value,
    'cancellationPolicy': ?policy.value,
  };

  bool get hasChanges =>
      photos.any((photo) => photo.path != null) ||
      jsonEncode(_payload(_savedUrls())) != _initial;

  Future<void> save() async {
    if (isSaving.value) return;
    final problem = _validate();
    if (problem != null) {
      _snack('Check your details', problem);
      return;
    }

    isSaving.value = true;
    try {
      await TripLoader.during(() async {
        // New photos go up first, in their place in the order.
        MediaService? media;
        final urls = <String>[];
        for (final photo in photos) {
          if (photo.url != null) {
            urls.add(photo.url!);
            continue;
          }
          media ??= Get.find<MediaService>();
          final result = await media.upload(photo.path!, purpose: 'listing');
          final url = result is Map ? result['fileUrl'] : null;
          if (url is String && url.isNotEmpty) urls.add(url);
        }
        await _partnerService.updateListing(listing.id, _payload(urls));
      });
    } on ApiException catch (error) {
      _snack('Could not save', error.message);
      return;
    } finally {
      isSaving.value = false;
    }

    _partnerService.clearCache();
    // After the loader has closed: closing the page inside it would pop
    // the loader instead.
    Get.back(result: true);
    _snack(
      'Saved',
      isLive
          ? 'Your changes are live.'
          : 'Sent for review. We will let you know once it is approved.',
    );
  }

  /// Back arrow / system back: confirm before throwing edits away.
  Future<void> leave() async {
    if (!hasChanges) {
      Get.back();
      return;
    }
    final discard = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your edits to this business will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Get.back(result: true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true) Get.back();
  }

  void _snack(String title, String message) =>
      Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
}
