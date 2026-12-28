import 'package:get/get.dart';

import '../../../data/models/listing_detail.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/pricing_service.dart';
import '../../../data/services/slot_service.dart';
import '../../../routes/app_pages.dart';
import '../../payment/controllers/payment_controller.dart';
import '../constants/booking_constants.dart';

/// Where the traveller is in the booking flow.
enum BookingStep { dateAndSlot, people }

/// Booking flow — pick a date and slot, then the party size, then pay.
class BookingController extends GetxController {
  final SlotService _slotService = Get.find<SlotService>();
  final PricingService _pricingService = Get.find<PricingService>();

  final listing = Rxn<ListingDetail>();
  final step = BookingStep.dateAndSlot.obs;

  /// Any date inside the month the calendar is showing.
  final month = DateTime(DateTime.now().year, DateTime.now().month).obs;
  final selectedDate = Rxn<DateTime>();

  /// A stay's check-out day (or the morning after an overnight slot).
  final checkOutDate = Rxn<DateTime>();

  /// A stay's check-in is picked and the next later tap sets check-out.
  final awaitingCheckOut = false.obs;

  /// The longest stay one booking can hold (the server's limit too).
  static const maxNights = 30;

  final slots = <ListingSlot>[].obs;
  final selectedSlot = Rxn<ListingSlot>();

  final pax = 1.obs;
  final wantsRefreshingRoom = false.obs;
  final isBillExpanded = false.obs;

  final isLoading = false.obs;
  final isBooking = false.obs;

  /// Availability for the month on screen, keyed by `yyyy-mm-dd`.
  final fullDays = <String>{}.obs;
  final offerDays = <String>{}.obs;
  final seasonDays = <String>{}.obs;

  /// Bill, filled by `GET /api/pricing/{id}` once a slot and pax are chosen.
  final basePrice = 0.0.obs;
  final discountedPrice = 0.0.obs;
  final couponDiscount = 0.0.obs;

  /// Flat fee per booking, on top of the charge (server's `bookingFee`).
  final bookingFee = 0.0.obs;

  /// All GST added at checkout (server's `gst`): on the service, plus on the
  /// stay for accommodation.
  final commissionGst = 0.0.obs;
  final savings = 0.0.obs;

  String get listingId => listing.value?.id ?? '';

  @override
  void onInit() {
    super.onInit();

    final args = Get.arguments;
    if (args is ListingDetail) {
      listing.value = args;
      slots.assignAll(args.slots);
      basePrice.value = args.originalPrice ?? args.price;
      discountedPrice.value = args.price;
    } else if (args is String) {
      listing.value = ListingDetail(id: args, name: '');
    }

    if (listingId.isNotEmpty) {
      loadAvailability();
    }
  }

  // ── Availability ────────────────────────────────────────────────────

  Future<void> loadAvailability() async {
    isLoading.value = true;
    try {
      final current = month.value;
      final data = await _slotService.getAvailability(
        listingId,
        month: '${current.year}-${current.month.toString().padLeft(2, '0')}',
      );
      if (data is Map<String, dynamic>) {
        final days = data['days'];
        if (days is List) {
          // `{days: [{date, tag, isAvailable}]}` — sort each date by its tag.
          final full = <String>{}, offer = <String>{}, season = <String>{};
          for (final day in days.whereType<Map>()) {
            final date = '${day['date'] ?? ''}';
            if (date.length < 10) continue;
            final key = date.substring(0, 10);
            final tag = '${day['tag'] ?? ''}';
            if (day['isAvailable'] == false || tag == 'unavailable') {
              full.add(key);
            } else if (tag == 'offer') {
              offer.add(key);
            } else if (tag == 'seasonal') {
              season.add(key);
            }
          }
          fullDays.assignAll(full);
          offerDays.assignAll(offer);
          seasonDays.assignAll(season);
        } else {
          fullDays.assignAll(_days(data['full'] ?? data['unavailable']));
          offerDays.assignAll(_days(data['offer']));
          seasonDays.assignAll(_days(data['seasonal'] ?? data['season']));
        }
      }
    } on ApiException catch (error) {
      Get.log('Availability load failed: $error');
    } finally {
      isLoading.value = false;
    }
  }

  Set<String> _days(dynamic value) {
    if (value is! List) return const {};
    return value.map((item) => '$item').toSet();
  }

  /// `yyyy-mm-dd`, the shape every slot and pricing endpoint expects.
  static String formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// "30 July Sun 2026" — the label on the check-in / check-out cards.
  static String formatLong(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${date.day} ${months[date.month - 1]} '
        '${weekdays[date.weekday - 1]} ${date.year}';
  }

  bool isFull(DateTime day) => fullDays.contains(formatDate(day));
  bool isOffer(DateTime day) => offerDays.contains(formatDate(day));
  bool isSeason(DateTime day) => seasonDays.contains(formatDate(day));

  // ── Selection ───────────────────────────────────────────────────────

  void previousMonth() {
    final current = month.value;
    month.value = DateTime(current.year, current.month - 1);
    loadAvailability();
  }

  void nextMonth() {
    final current = month.value;
    month.value = DateTime(current.year, current.month + 1);
    loadAvailability();
  }

  /// Sold by the night with no sessions: the guest picks check-in and
  /// check-out, and every night between is booked. Never a houseboat: those
  /// are booked one date at a time, by slot.
  bool get isStay =>
      !isHouseboat && (listing.value?.isPerNight ?? false) && slots.isEmpty;

  /// Houseboats: one date, then a slot (Day Trip, Overnight, Night Stay).
  bool get isHouseboat =>
      (listing.value?.type ?? '').toLowerCase() == 'houseboat';

  /// The chosen date's slots have been fetched (so "no slots" is real, not
  /// still loading).
  final slotsLoaded = false.obs;

  /// A houseboat date with nothing to book: the guest picks another date.
  bool get noSlotsOnDate => isHouseboat && slotsLoaded.value && slots.isEmpty;

  void selectDate(DateTime day) {
    final checkIn = selectedDate.value;

    // Second tap on a stay: a later day is the check-out. It may be a full
    // day — the guest leaves that morning and doesn't need the night.
    if (isStay &&
        awaitingCheckOut.value &&
        checkIn != null &&
        _dayDiff(checkIn, day) > 0) {
      _setCheckOut(checkIn, day);
      return;
    }

    if (isFull(day)) return;
    selectedDate.value = day;
    // A new date invalidates whatever slot was chosen for the old one.
    selectedSlot.value = null;
    checkOutDate.value = null;
    awaitingCheckOut.value = false;
    finalAmount.value = null;
    slotsLoaded.value = false;
    loadSlots();
  }

  /// Whole days from [from] to [to], ignoring the time of day.
  static int _dayDiff(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  static DateTime _plusDays(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  void _setCheckOut(DateTime checkIn, DateTime checkOut) {
    final count = _dayDiff(checkIn, checkOut);
    if (count > maxNights) {
      _snack(
        BookingStrings.maxNightsTitle,
        BookingStrings.maxNights(maxNights),
      );
      return;
    }

    // Every night slept must be free; the check-out day itself needn't be.
    for (var i = 1; i < count; i++) {
      final night = _plusDays(checkIn, i);
      if (isFull(night)) {
        _snack(
          BookingStrings.errorTitle,
          BookingStrings.nightUnavailable(formatLong(night)),
        );
        return;
      }
    }

    checkOutDate.value = checkOut;
    awaitingCheckOut.value = false;
    finalAmount.value = null;
    refreshPricing();
  }

  /// Puts a stay back to one night from its check-in, ready for a new check-out.
  void _resetToOneNight() {
    final checkIn = selectedDate.value;
    if (checkIn == null) return;
    checkOutDate.value = _plusDays(checkIn, 1);
    awaitingCheckOut.value = true;
  }

  void _snack(String title, String message) => Get.snackbar(
    title,
    message,
    duration: BookingDurations.snackbar,
    snackPosition: SnackPosition.BOTTOM,
  );

  Future<void> loadSlots() async {
    final date = selectedDate.value;
    if (date == null) return;

    try {
      final data = await _slotService.getSlots(listingId, formatDate(date));
      // `{slots: [...]}` from the API; a bare list from older builds.
      final items = data is Map ? data['slots'] : data;
      if (items is List) {
        slots.assignAll(
          items.whereType<Map<String, dynamic>>().map(ListingSlot.fromJson),
        );
      }
      if (data is Map && slots.isEmpty) {
        // A stay starts as one night; the next later tap picks check-out.
        if (isStay) _resetToOneNight();

        // A per-night stay: the day's own price is the price.
        final price = _toDouble(data['price']);
        if (price != null && price > 0) {
          basePrice.value = price;
          discountedPrice.value = price;
        }
        refreshPricing();
      }
    } on ApiException catch (error) {
      Get.log('Slots load failed: $error');
      // Fall back to the slots the listing already advertised.
      slots.assignAll(listing.value?.slots ?? const []);
    } finally {
      if (selectedDate.value == date) slotsLoaded.value = true;
    }
  }

  void selectSlot(ListingSlot slot) {
    if (!slot.isAvailable) return;
    selectedSlot.value = slot;
    basePrice.value = slot.originalPrice ?? slot.price;
    discountedPrice.value = slot.price;

    // Overnight slots need a second date; day trips do not.
    final date = selectedDate.value;
    if (_isOvernight(slot) && date != null) {
      checkOutDate.value = date.add(const Duration(days: 1));
    } else {
      checkOutDate.value = null;
    }
    refreshPricing();
  }

  bool _isOvernight(ListingSlot slot) {
    final name = slot.name.toLowerCase();
    return name.contains('overnight') || name.contains('night');
  }

  bool get needsDateRange {
    if (isStay) return true;
    // A houseboat's slot already says when it ends.
    if (isHouseboat) return false;
    final slot = selectedSlot.value;
    return slot != null && _isOvernight(slot);
  }

  /// A stay's check-out day, sent only for more than one night.
  String? get _checkOutParam {
    final checkOut = checkOutDate.value;
    return isStay && checkOut != null && totalDays > 1
        ? formatDate(checkOut)
        : null;
  }

  void toggleRefreshingRoom() => wantsRefreshingRoom.toggle();

  void setPax(int value) {
    final detail = listing.value;
    final min = detail?.minPax ?? 1;
    final max = detail?.maxPax ?? 60;
    pax.value = value.clamp(min, max);
    refreshPricing();
  }

  void toggleBill() => isBillExpanded.toggle();

  // ── Pricing ─────────────────────────────────────────────────────────

  /// Total nights, which is what the bill's "Total Days" row counts.
  int get totalDays {
    final start = selectedDate.value;
    final end = checkOutDate.value;
    if (start == null || end == null) return 1;
    final nights = end.difference(start).inDays;
    return nights < 1 ? 1 : nights;
  }

  double get total =>
      finalAmount.value ??
      (discountedPrice.value * totalDays) +
          commissionGst.value +
          bookingFee.value -
          couponDiscount.value;

  /// Server quote for the whole party: `basePrice` and `discountedPrice`
  /// already cover every guest, `finalAmount` is what will be charged.
  final finalAmount = RxnDouble();

  Future<void> refreshPricing() async {
    final slot = selectedSlot.value;
    final date = selectedDate.value;
    if (date == null || (slot == null && slots.isNotEmpty)) return;

    try {
      final data = await _pricingService.getPricing(
        listingId,
        slotId: slot?.id,
        pax: pax.value,
        date: formatDate(date),
        checkOutDate: _checkOutParam,
      );
      if (data is Map<String, dynamic>) {
        basePrice.value = _toDouble(data['basePrice']) ?? basePrice.value;
        discountedPrice.value =
            _toDouble(data['discountedPrice']) ?? discountedPrice.value;
        couponDiscount.value = _toDouble(data['couponDiscount']) ?? 0;
        bookingFee.value = _toDouble(data['bookingFee']) ?? 0;
        commissionGst.value =
            _toDouble(data['gst']) ?? _toDouble(data['serviceFeeGst']) ?? 0;
        finalAmount.value = _toDouble(data['finalAmount']);
        savings.value =
            _toDouble(data['savings']) ??
            (basePrice.value - discountedPrice.value) + couponDiscount.value;
      }
    } on ApiException catch (error) {
      Get.log('Pricing load failed: $error');
      if (_checkOutParam != null) {
        // A night in the stay isn't open (often in a month not on screen):
        // say so and fall back to one night.
        _snack(BookingStrings.errorTitle, error.message);
        _resetToOneNight();
        finalAmount.value = null;
        await refreshPricing();
        return;
      }
      // Keep the slot's own prices; they are already on screen.
      savings.value = basePrice.value - discountedPrice.value;
    }
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// `₹1,21,500` — Indian digit grouping.
  static String formatRupees(double amount) {
    final whole = amount.round().abs().toString();
    if (whole.length <= 3) {
      return '₹$whole';
    }
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.insert(0, rest);
    }
    return '₹${groups.join(',')},$last3';
  }

  // ── Navigation ──────────────────────────────────────────────────────

  /// Stays sold by the night have no sessions to pick.
  bool get canContinue =>
      selectedDate.value != null &&
      (selectedSlot.value != null || (slots.isEmpty && !isHouseboat));

  void goBack() {
    if (step.value == BookingStep.people) {
      step.value = BookingStep.dateAndSlot;
      isBillExpanded.value = false;
      return;
    }
    Get.back();
  }

  void continueToPeople() {
    if (!canContinue) return;
    step.value = BookingStep.people;
    refreshPricing();
  }

  Future<void> book() async {
    final slot = selectedSlot.value;
    final date = selectedDate.value;
    if (!canContinue || date == null || isBooking.value) return;

    isBooking.value = true;
    try {
      // Holds the slot for a few minutes and returns the booking, priced.
      final data = await _pricingService.initiateBooking(
        listingId: listingId,
        slotId: slot?.id,
        date: formatDate(date),
        checkOutDate: _checkOutParam,
        pax: pax.value,
      );
      final booking = data is Map ? data.cast<String, dynamic>() : null;
      final pricing = booking?['pricing'] is Map
          ? (booking!['pricing'] as Map).cast<String, dynamic>()
          : const <String, dynamic>{};
      final detail = listing.value;
      final tripFee =
          _toDouble(pricing['discountedPrice']) ??
          discountedPrice.value * totalDays;
      final originalFee =
          _toDouble(pricing['basePrice']) ?? basePrice.value * totalDays;
      final coupon =
          _toDouble(pricing['couponDiscount']) ?? couponDiscount.value;
      // GST and the booking fee are added on top of the trip fee; the
      // server's finalAmount is what Razorpay will be asked to charge.
      final gst =
          _toDouble(pricing['gst']) ??
          _toDouble(pricing['serviceFeeGst']) ??
          commissionGst.value;
      final fee = _toDouble(pricing['bookingFee']) ?? bookingFee.value;
      final charged = _toDouble(pricing['finalAmount']) ?? finalAmount.value;
      final bookingId = booking?['id']?.toString();
      if (bookingId == null || bookingId.isEmpty) {
        throw const ApiException(message: 'The booking could not be started.');
      }
      Get.toNamed(
        Routes.PAYMENT,
        arguments: PaymentArgs(
          listingName: detail?.name ?? '',
          tripFee: tripFee,
          originalTripFee: originalFee > tripFee ? originalFee : null,
          platformFee: fee,
          gst: gst,
          couponDiscount: coupon,
          finalAmount: charged,
          savings: (originalFee - tripFee) + coupon,
          bookingId: bookingId,
          imageUrl: (detail?.imageUrls.isNotEmpty ?? false)
              ? detail!.imageUrls.first
              : null,
        ),
      );
    } on ApiException catch (error) {
      Get.log('Booking failed: $error');
      _snack(BookingStrings.errorTitle, error.message);
    } finally {
      isBooking.value = false;
    }
  }
}
