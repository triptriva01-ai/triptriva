import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';

import '../../../data/models/geo_place.dart';
import '../../../data/models/gst.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/geo_service.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/media_service.dart';
import '../../../data/services/partner_service.dart';
import '../../../widgets/trip_loader.dart';
import '../../../utils/dispose_later.dart';

/// Every screen in the "Add Activity" wizard, in the order the partner walks
/// through them. The four headline steps from the design each expand into
/// several screens; [majorStep] maps a screen back to its headline number.
enum OnboardingStep {
  welcome,
  // 1 — Tell us about your place.
  placeIntro,
  activityType,
  location,
  address,
  planDetails,
  slots,
  // 2 — Make it stand out.
  standOutIntro,
  listingName,
  listingDetails,
  facilities,
  photos,
  // 3 — Pricing and booking type.
  pricingIntro,
  basePrice,
  seasonPricing,
  discounts,
  bookingType,
  cancellationPolicy,
  // 4 — Finish up and publish.
  finishIntro,
  aboutYou,
  gstRegistration,
  proof,
  // Reached from `proof`; not part of the 4-step progress.
  phoneEntry,
  identityType,
  panEntry,
  aadhaarEntry,
  identityCapture,
}

/// How a guest's reservation is accepted.
enum PartnerBookingType { reviewFirst, instant }

/// What [PartnerOnboardingController.publish] achieved.
enum _PublishOutcome { listingSubmitted, applicationSent, applicationPending }

/// The refund plan guests get when they cancel. Values match the backend's
/// `cancellationPolicy`; the tiers are applied there (RefundCalculator).
enum PartnerCancellationPolicy {
  flexible(
    title: 'Flexible policy',
    badge: 'Customer-friendly',
    tiers: [
      ('7+ days before check-in', 100),
      ('3–6 days', 75),
      ('24–72 hours', 50),
      ('Less than 24 hours', 0),
      ('No-show', 0),
    ],
  ),
  moderate(
    title: 'Moderate policy',
    tiers: [
      ('7+ days', 100),
      ('3–6 days', 50),
      ('24–72 hours', 25),
      ('Less than 24 hours', 0),
      ('No-show', 0),
    ],
  );

  const PartnerCancellationPolicy({
    required this.title,
    required this.tiers,
    this.badge,
  });

  final String title;
  final String? badge;

  /// (when the guest cancels, % of the payment refunded).
  final List<(String, int)> tiers;
}

/// Partner listing creation — Sheet2 Page 01 and the screens behind
/// "Get started".
class PartnerOnboardingController extends GetxController {
  final PartnerService _partnerService = Get.find<PartnerService>();
  final AuthService _authService = Get.find<AuthService>();

  final step = OnboardingStep.welcome.obs;
  final isSubmitting = false.obs;

  // ── Step 1: the place ───────────────────────────────────────────────
  static const activityTypes = [
    'Houseboat',
    'Adventure',
    'Homestay',
    'Freshen-up room',
  ];
  final selectedActivityType = RxnInt();

  final locationQuery = TextEditingController();
  final addressLine1 = TextEditingController();
  final addressLine2 = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final pincode = TextEditingController();
  final showPreciseLocation = true.obs;

  // ── Map: search, current location and the pin ──
  final pinnedPoint = Rxn<GeoPoint>();
  final suggestions = <PlaceSuggestion>[].obs;
  final isLocating = false.obs;
  final locationError = ''.obs;
  String _placesSession = GeoService.newSessionToken();
  Timer? _searchDebounce;

  void onLocationQueryChanged(String text) {
    step.refresh();
    _searchDebounce?.cancel();
    if (text.trim().length < 2) {
      suggestions.clear();
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        suggestions.assignAll(
          await Get.find<GeoService>().autocomplete(
            text.trim(),
            sessionToken: _placesSession,
            near: pinnedPoint.value,
          ),
        );
        locationError.value = '';
      } on ApiException catch (error) {
        suggestions.clear();
        locationError.value = error.statusCode == 503
            ? 'Search is unavailable — type your address and continue.'
            : error.message;
      }
    });
  }

  Future<void> selectSuggestion(PlaceSuggestion suggestion) async {
    suggestions.clear();
    try {
      final place = await Get.find<GeoService>().place(
        suggestion.placeId,
        sessionToken: _placesSession,
      );
      _applyPlace(place);
    } on ApiException catch (error) {
      locationError.value = error.message;
    } finally {
      _placesSession = GeoService.newSessionToken();
    }
  }

  Future<void> useCurrentLocation() async {
    isLocating.value = true;
    locationError.value = '';
    try {
      final point = await Get.find<GeoService>().currentLocation();
      pinnedPoint.value = point;
      await _fillFromPoint(point);
    } on LocationUnavailable catch (error) {
      locationError.value = error.message;
    } catch (error) {
      locationError.value = 'Could not get your location.';
    } finally {
      isLocating.value = false;
    }
  }

  /// The user dragged the map. On the search step the address follows the
  /// pin; on the confirm step only the point moves.
  Future<void> onPinMoved(GeoPoint point) async {
    pinnedPoint.value = point;
    if (step.value == OnboardingStep.location) await _fillFromPoint(point);
  }

  Future<void> _fillFromPoint(GeoPoint point) async {
    try {
      final place = await Get.find<GeoService>().reverse(point);
      _applyPlace(place, keepPoint: point);
    } on ApiException {
      if (locationQuery.text.trim().isEmpty) {
        locationQuery.text = point.label;
      }
      step.refresh();
    }
  }

  void _applyPlace(ResolvedPlace place, {GeoPoint? keepPoint}) {
    pinnedPoint.value = keepPoint ?? place.point;
    locationQuery.text = place.formattedAddress;
    if (place.addressLine.isNotEmpty) addressLine1.text = place.addressLine;
    if (place.locality.isNotEmpty) addressLine2.text = place.locality;
    if (place.city.isNotEmpty) city.text = place.city;
    if (place.state.isNotEmpty) state.text = place.state;
    if (place.pincode.isNotEmpty) pincode.text = place.pincode;
    step.refresh();
  }

  /// With "precise location" off, guests see a point rounded to ~1 km.
  Map<String, double> get _coordinates {
    final point = pinnedPoint.value;
    if (point == null) return const {};
    final digits = showPreciseLocation.value ? 6 : 2;
    double round(double v) => double.parse(v.toStringAsFixed(digits));
    return {
      'latitude': round(point.latitude),
      'longitude': round(point.longitude),
    };
  }

  final guests = 1.obs;
  final bedrooms = 1.obs;
  final beds = 1.obs;
  final bathrooms = 1.obs;

  /// Bookable windows within a day; each is a start/end pair.
  final slots = <({String start, String end})>[
    (start: '00 : 00 AM', end: '00 : 00 AM'),
  ].obs;

  // ── Step 2: making it stand out ─────────────────────────────────────
  static const essentialFacilities = [
    'Wi-Fi',
    'TV',
    'Parking space',
    'Gym',
    'Air conditioning',
  ];
  static const foodFacilities = ['Breakfast', 'Meal', 'Dinner'];
  final selectedFacilities = <String>{}.obs;

  /// Local file paths for now; uploaded on submit.
  final photoPaths = <String>[].obs;
  static const minimumPhotos = 5;

  final listingTitle = TextEditingController();
  final listingDescription = TextEditingController();
  final instructions = <String>[].obs;
  final instructionDraft = TextEditingController();

  static const titleMaxLength = 50;

  // ── Step 3: pricing ─────────────────────────────────────────────────
  final basePriceValue = 5000.0.obs;
  final guestServiceFeePercent = 10.0.obs;
  final hostServiceFeePercent = 4.0.obs;

  final seasonPercent = 100.0.obs;
  final startingDiscountPercent = 40.0.obs;
  final offSeasonDiscountPercent = 20.0.obs;

  /// Days marked as season / off season, keyed by `yyyy-mm-dd`.
  final seasonDays = <String>{}.obs;
  final offSeasonDays = <String>{}.obs;

  final bookingType = PartnerBookingType.reviewFirst.obs;

  final cancellationPolicy = PartnerCancellationPolicy.flexible.obs;

  // ── Step 4: verification ────────────────────────────────────────────
  final partnerNameField = TextEditingController();
  final partnerEmailField = TextEditingController();

  final phoneNumber = TextEditingController();
  final dialCode = '91'.obs;
  final isPhoneVerified = false.obs;

  /// "Add your number" OTP state — `/api/auth/phone/otp` and `/phone/verify`.
  final phoneCode = TextEditingController();
  final isOtpSent = false.obs;
  final isSendingOtp = false.obs;
  final isVerifyingOtp = false.obs;
  final otpError = ''.obs;
  final secondsUntilResend = 0.obs;

  /// The number the current code was sent to — verify must use the same one.
  String _otpPhone = '';
  Timer? _resendTicker;

  /// For a partner who chooses not to use Aadhaar (the law lets them):
  /// a photo of one of these, reviewed by the team. Aadhaar itself is only
  /// ever checked through DigiLocker, never photographed.
  static const identityDocuments = ['Driving licence', 'Passport', 'Voter ID'];

  /// The partner's explicit agreement to TripTriva keeping their ID and
  /// licence photos for verification (DPDP Act s.6). Uploading needs it.
  final documentConsent = false.obs;
  final selectedDocument = RxnInt();
  final isIdentityVerified = false.obs;
  final isLicenceVerified = false.obs;

  /// The capture screen is shared: true while it is taking the activity
  /// licence rather than the government ID.
  final capturingLicence = false.obs;
  final isUploadingDocument = false.obs;

  /// Uploaded document URLs (purpose "document"), sent with the application.
  String _identityDocumentUrl = '';
  String _licenceDocumentUrl = '';

  /// Local path of the photo just captured, previewed on the capture screen.
  final capturedPreviewPath = ''.obs;

  // ── PAN check (Cashfree Secure ID, through the server) — required ──
  final panNumber = TextEditingController();
  final panName = TextEditingController();
  final panDateOfBirth = Rxn<DateTime>();
  final isVerifyingPan = false.obs;
  final panError = ''.obs;

  /// False once the server says PAN checks aren't set up: PAN is then
  /// photographed like the other IDs.
  final panCheckAvailable = true.obs;

  /// The PAN the server verified for this account; empty until then.
  final verifiedPan = ''.obs;
  final verifiedPanName = ''.obs;

  /// Typed while PAN checks were unavailable: sent for the team to check.
  final unverifiedPan = ''.obs;

  static final _panPattern = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');

  bool get _panTyped =>
      _panPattern.hasMatch(panNumber.text.trim().toUpperCase());

  bool get canVerifyPan =>
      _panTyped &&
      (!panCheckAvailable.value ||
          (panName.text.trim().length >= 2 && panDateOfBirth.value != null)) &&
      !isVerifyingPan.value;

  bool get isPanDone =>
      verifiedPan.value.isNotEmpty || unverifiedPan.value.isNotEmpty;

  /// The PAN sent with the application.
  String get _applicationPan =>
      verifiedPan.value.isNotEmpty ? verifiedPan.value : unverifiedPan.value;

  // ── Aadhaar through DigiLocker (Cashfree Secure ID) ──
  final aadhaarCheckAvailable = true.obs;

  /// "XXXX XXXX 1234" once shared; only the last four digits exist anywhere.
  final aadhaarMasked = ''.obs;
  final aadhaarName = ''.obs;
  final isStartingAadhaar = false.obs;

  /// DigiLocker is open (or was): the result is collected on return.
  final isAwaitingAadhaar = false.obs;
  final aadhaarError = ''.obs;
  AppLifecycleListener? _lifecycle;

  bool get isAadhaarVerified => aadhaarMasked.value.isNotEmpty;

  // ── "Are you registered under GST?" — required; decides TCS on payouts ──
  final gstRegistered = RxnBool();
  final gstinField = TextEditingController();
  final gstStateCode = RxnString();

  String get _gstin => gstinField.text.trim().toUpperCase();

  /// What's wrong with the GSTIN, once all 15 characters are typed.
  String get gstError {
    if (gstRegistered.value != true || _gstin.length < 15) return '';
    return gstinProblem(_gstin, gstStateCode.value) ?? '';
  }

  bool get isGstAnswered =>
      gstRegistered.value == false ||
      (gstRegistered.value == true &&
          gstStateCode.value != null &&
          gstinProblem(_gstin, gstStateCode.value) == null);

  void setGstRegistered(bool registered) {
    gstRegistered.value = registered;
    // The registration is usually in the state the business is in.
    if (registered && gstStateCode.value == null) {
      gstStateCode.value = gstStateCodeFor(state.text);
    }
  }

  void setGstState(String? code) => gstStateCode.value = code;

  // ── Derived state ───────────────────────────────────────────────────

  /// 1-4 for the headline step, or null on screens outside the progress.
  int? get majorStep {
    return switch (step.value) {
      OnboardingStep.welcome => null,
      OnboardingStep.placeIntro ||
      OnboardingStep.activityType ||
      OnboardingStep.location ||
      OnboardingStep.address ||
      OnboardingStep.planDetails ||
      OnboardingStep.slots => 1,
      OnboardingStep.standOutIntro ||
      OnboardingStep.listingName ||
      OnboardingStep.listingDetails ||
      OnboardingStep.facilities ||
      OnboardingStep.photos => 2,
      OnboardingStep.pricingIntro ||
      OnboardingStep.basePrice ||
      OnboardingStep.seasonPricing ||
      OnboardingStep.discounts ||
      OnboardingStep.bookingType ||
      OnboardingStep.cancellationPolicy => 3,
      OnboardingStep.finishIntro ||
      OnboardingStep.aboutYou ||
      OnboardingStep.gstRegistration ||
      OnboardingStep.proof => 4,
      _ => null,
    };
  }

  String? get progressLabel {
    final major = majorStep;
    return major == null ? null : '$major / 4';
  }

  /// Guest-facing price, i.e. what the traveller is charged before tax.
  double get guestPrice =>
      basePriceValue.value * (1 + guestServiceFeePercent.value / 100);

  /// What lands in the partner's account after the host service fee.
  double get partnerEarnings =>
      basePriceValue.value * (1 - hostServiceFeePercent.value / 100);

  /// Whether the current screen has enough information to advance.
  bool get canAdvance {
    return switch (step.value) {
      OnboardingStep.activityType => selectedActivityType.value != null,
      OnboardingStep.location => locationQuery.text.trim().isNotEmpty,
      OnboardingStep.address => addressLine1.text.trim().isNotEmpty,
      OnboardingStep.listingName => listingTitle.text.trim().isNotEmpty,
      OnboardingStep.photos => photoPaths.length >= minimumPhotos,
      OnboardingStep.aboutYou =>
        partnerNameField.text.trim().isNotEmpty &&
            isValidEmail(partnerEmailField.text),
      OnboardingStep.gstRegistration => isGstAnswered,
      OnboardingStep.proof =>
        isPhoneVerified.value &&
            isPanDone &&
            isIdentityVerified.value &&
            isLicenceVerified.value,
      _ => true,
    };
  }

  @override
  void onClose() {
    _lifecycle?.dispose();
    _resendTicker?.cancel();
    _searchDebounce?.cancel();
    disposeLater([
      phoneCode,
      locationQuery,
      addressLine1,
      addressLine2,
      city,
      state,
      pincode,
      listingTitle,
      listingDescription,
      instructionDraft,
      partnerNameField,
      partnerEmailField,
      phoneNumber,
      panNumber,
      panName,
      gstinField,
    ]);
    super.onClose();
  }

  // ── Navigation ──────────────────────────────────────────────────────

  static const _order = OnboardingStep.values;

  void next() {
    if (!canAdvance) {
      return;
    }
    if (step.value == OnboardingStep.proof) {
      publish();
      return;
    }
    // The verification sub-screens return to `proof` rather than running on
    // into the next enum value.
    if (step.value == OnboardingStep.phoneEntry ||
        step.value == OnboardingStep.identityType ||
        step.value == OnboardingStep.panEntry ||
        step.value == OnboardingStep.aadhaarEntry ||
        step.value == OnboardingStep.identityCapture) {
      step.value = OnboardingStep.proof;
      return;
    }
    final index = _order.indexOf(step.value);
    if (index < _order.length - 1) {
      step.value = _order[index + 1];
    }
  }

  void back() {
    switch (step.value) {
      case OnboardingStep.welcome:
        Get.back();
      case OnboardingStep.phoneEntry:
      case OnboardingStep.panEntry:
      case OnboardingStep.aadhaarEntry:
        step.value = OnboardingStep.proof;
      case OnboardingStep.identityType:
        step.value = OnboardingStep.aadhaarEntry;
      case OnboardingStep.identityCapture:
        step.value = capturingLicence.value
            ? OnboardingStep.proof
            : OnboardingStep.identityType;
      default:
        final index = _order.indexOf(step.value);
        step.value = _order[index - 1];
    }
  }

  void goTo(OnboardingStep target) => step.value = target;

  /// Leaves the wizard, keeping everything entered so far on this device.
  /// The draft is restored the next time the wizard opens.
  Future<void> saveAndExit() async {
    try {
      final key = await _draftKey();
      if (key != null) {
        await _draftStorage.write(key: key, value: jsonEncode(_draftJson()));
      }
    } catch (error) {
      Get.log('Saving the onboarding draft failed: $error');
    }
    Get.back();
    _snack('Draft saved', 'Pick up where you left off next time.');
  }

  // ── Draft ───────────────────────────────────────────────────────────

  static const _draftStorage = FlutterSecureStorage();

  /// The one shared key drafts used to be saved under. Whose draft it holds
  /// can't be told, so it's deleted rather than shown to anyone.
  static const _legacyDraftKey = 'triptriva.partnerOnboardingDraft';

  /// Each account has its own draft, so someone else signing in on this
  /// phone starts their own application. Null when no one is signed in.
  static Future<String?> _draftKey() async {
    final userId = (await AdminSession.ensureLoaded())?.id ?? '';
    return userId.isEmpty ? null : '$_legacyDraftKey.$userId';
  }

  @override
  void onInit() {
    super.onInit();
    _restoreDraft();
    _loadIdentity();
    // Back from DigiLocker in the browser: collect the result.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (isAwaitingAadhaar.value) checkAadhaar();
      },
    );
  }

  /// Whether PAN checks are available, and a PAN this account already
  /// verified (on another phone, or before the app was closed).
  Future<void> _loadIdentity() async {
    try {
      final identity = await _partnerService.getIdentity();
      if (isClosed) return;
      _applyIdentity(identity);
    } catch (error) {
      // Offline or an older server: the photo flow still works.
      Get.log('Loading the identity status failed: $error');
    }
  }

  /// Applies the server's identity status (GET /identity and friends).
  void _applyIdentity(Map<String, dynamic> identity) {
    panCheckAvailable.value = identity['panCheckAvailable'] != false;
    aadhaarCheckAvailable.value = identity['aadhaarCheckAvailable'] != false;
    final pan = '${identity['pan'] ?? ''}';
    if (pan.isNotEmpty) {
      verifiedPan.value = pan;
      verifiedPanName.value = '${identity['panName'] ?? ''}';
    }
    final aadhaar = '${identity['aadhaarMasked'] ?? ''}';
    if (aadhaar.isNotEmpty) {
      aadhaarMasked.value = aadhaar;
      aadhaarName.value = '${identity['aadhaarName'] ?? ''}';
    }
    isIdentityVerified.value =
        isAadhaarVerified || _identityDocumentUrl.isNotEmpty;
  }

  Map<String, dynamic> _draftJson() => {
    'step': step.value.name,
    'activityType': selectedActivityType.value,
    'location': locationQuery.text,
    'address1': addressLine1.text,
    'address2': addressLine2.text,
    'city': city.text,
    'state': state.text,
    'pincode': pincode.text,
    'precise': showPreciseLocation.value,
    'guests': guests.value,
    'bedrooms': bedrooms.value,
    'beds': beds.value,
    'bathrooms': bathrooms.value,
    'slots': [
      for (final slot in slots) {'start': slot.start, 'end': slot.end},
    ],
    'facilities': selectedFacilities.toList(),
    'photos': photoPaths.toList(),
    'title': listingTitle.text,
    'description': listingDescription.text,
    'instructions': instructions.toList(),
    'basePrice': basePriceValue.value,
    'seasonPercent': seasonPercent.value,
    'startingDiscount': startingDiscountPercent.value,
    'offSeasonDiscount': offSeasonDiscountPercent.value,
    'seasonDays': seasonDays.toList(),
    'offSeasonDays': offSeasonDays.toList(),
    'bookingType': bookingType.value.name,
    'cancellationPolicy': cancellationPolicy.value.name,
    'partnerName': partnerNameField.text,
    'partnerEmail': partnerEmailField.text,
    'phone': phoneNumber.text,
    'dialCode': dialCode.value,
    'phoneVerified': isPhoneVerified.value,
    'document': selectedDocument.value,
    'identityUrl': _identityDocumentUrl,
    'documentConsent': documentConsent.value,
    'lat': pinnedPoint.value?.latitude,
    'lng': pinnedPoint.value?.longitude,
    'licenceUrl': _licenceDocumentUrl,
    // The date of birth isn't kept on the phone; the server keeps only
    // that it matched.
    'pan': panNumber.text,
    'panName': panName.text,
    'unverifiedPan': unverifiedPan.value,
    'gstRegistered': gstRegistered.value,
    'gstin': gstinField.text,
    'gstState': gstStateCode.value,
  };

  Future<void> _restoreDraft() async {
    Map<String, dynamic> d;
    try {
      await _draftStorage.delete(key: _legacyDraftKey);
      final key = await _draftKey();
      if (key == null) return;
      final raw = await _draftStorage.read(key: key);
      // Left the wizard while the draft was loading: its fields are gone.
      if (isClosed || raw == null || raw.isEmpty) return;
      d = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (error) {
      Get.log('Reading the onboarding draft failed: $error');
      return;
    }

    String text(String key) => d[key] is String ? d[key] as String : '';
    int count(String key, int fallback) =>
        d[key] is num ? (d[key] as num).toInt() : fallback;
    double number(String key, double fallback) =>
        d[key] is num ? (d[key] as num).toDouble() : fallback;
    List<String> strings(String key) => d[key] is List
        ? (d[key] as List).whereType<String>().toList()
        : const [];

    selectedActivityType.value = d['activityType'] is int
        ? d['activityType'] as int
        : null;
    locationQuery.text = text('location');
    addressLine1.text = text('address1');
    addressLine2.text = text('address2');
    city.text = text('city');
    state.text = text('state');
    pincode.text = text('pincode');
    showPreciseLocation.value = d['precise'] != false;
    guests.value = count('guests', 1);
    bedrooms.value = count('bedrooms', 1);
    beds.value = count('beds', 1);
    bathrooms.value = count('bathrooms', 1);
    final savedSlots = d['slots'];
    if (savedSlots is List && savedSlots.isNotEmpty) {
      slots.assignAll([
        for (final slot in savedSlots.whereType<Map>())
          (start: '${slot['start'] ?? ''}', end: '${slot['end'] ?? ''}'),
      ]);
    }
    // Drafts saved before the facility names were corrected.
    const renamed = {'Wifi': 'Wi-Fi', 'Air condition': 'Air conditioning'};
    selectedFacilities.assignAll(
      strings('facilities').map((name) => renamed[name] ?? name),
    );
    // Picked photos sit in a temp folder the OS may have cleared since.
    photoPaths.assignAll(
      strings('photos').where((path) => File(path).existsSync()),
    );
    listingTitle.text = text('title');
    listingDescription.text = text('description');
    instructions.assignAll(strings('instructions'));
    basePriceValue.value = number('basePrice', basePriceValue.value);
    seasonPercent.value = number('seasonPercent', seasonPercent.value);
    startingDiscountPercent.value = number(
      'startingDiscount',
      startingDiscountPercent.value,
    );
    offSeasonDiscountPercent.value = number(
      'offSeasonDiscount',
      offSeasonDiscountPercent.value,
    );
    seasonDays.assignAll(strings('seasonDays'));
    offSeasonDays.assignAll(strings('offSeasonDays'));
    bookingType.value = PartnerBookingType.values.firstWhere(
      (type) => type.name == d['bookingType'],
      orElse: () => PartnerBookingType.reviewFirst,
    );
    cancellationPolicy.value = PartnerCancellationPolicy.values.firstWhere(
      (policy) => policy.name == d['cancellationPolicy'],
      orElse: () => PartnerCancellationPolicy.flexible,
    );
    partnerNameField.text = text('partnerName');
    partnerEmailField.text = text('partnerEmail');
    phoneNumber.text = text('phone');
    if (text('dialCode').isNotEmpty) dialCode.value = text('dialCode');
    isPhoneVerified.value = d['phoneVerified'] == true;
    selectedDocument.value = d['document'] is int ? d['document'] as int : null;
    // Only private references ("doc:…"): photos uploaded before documents
    // became private had public links, which the server no longer accepts.
    String document(String key) =>
        text(key).startsWith('doc:') ? text(key) : '';
    _identityDocumentUrl = document('identityUrl');
    _licenceDocumentUrl = document('licenceUrl');
    documentConsent.value = d['documentConsent'] == true;
    pinnedPoint.value = GeoPoint.tryParse(d['lat'], d['lng']);
    panNumber.text = text('pan');
    panName.text = text('panName');
    unverifiedPan.value = text('unverifiedPan');
    gstRegistered.value = d['gstRegistered'] is bool
        ? d['gstRegistered'] as bool
        : null;
    gstinField.text = text('gstin');
    gstStateCode.value = gstStates.containsKey(text('gstState'))
        ? text('gstState')
        : null;
    // An Aadhaar verified meanwhile (see _loadIdentity) counts too.
    isIdentityVerified.value =
        _identityDocumentUrl.isNotEmpty || isAadhaarVerified;
    isLicenceVerified.value = _licenceDocumentUrl.isNotEmpty;

    final saved = OnboardingStep.values.firstWhere(
      (value) => value.name == d['step'],
      orElse: () => OnboardingStep.welcome,
    );
    // Verification sub-screens reopen on their parent checklist.
    step.value = switch (saved) {
      OnboardingStep.phoneEntry ||
      OnboardingStep.identityType ||
      OnboardingStep.panEntry ||
      OnboardingStep.aadhaarEntry ||
      OnboardingStep.identityCapture => OnboardingStep.proof,
      _ => saved,
    };
  }

  Future<void> _clearDraft() async {
    try {
      final key = await _draftKey();
      if (key != null) await _draftStorage.delete(key: key);
    } catch (error) {
      Get.log('Clearing the onboarding draft failed: $error');
    }
  }

  void openHelp() => Get.toNamed(Routes.CUSTOMER_SUPPORT);

  // ── Field updates ───────────────────────────────────────────────────

  void selectActivityType(int index) => selectedActivityType.value = index;

  void toggleFacility(String facility) {
    if (selectedFacilities.contains(facility)) {
      selectedFacilities.remove(facility);
    } else {
      selectedFacilities.add(facility);
    }
  }

  void adjustGuests(int delta) =>
      guests.value = (guests.value + delta).clamp(1, 50);
  void adjustBedrooms(int delta) =>
      bedrooms.value = (bedrooms.value + delta).clamp(0, 30);
  void adjustBeds(int delta) => beds.value = (beds.value + delta).clamp(0, 50);
  void adjustBathrooms(int delta) =>
      bathrooms.value = (bathrooms.value + delta).clamp(0, 30);

  void addSlot() => slots.add((start: '00 : 00 AM', end: '00 : 00 AM'));

  void removeSlot(int index) {
    if (slots.length > 1) {
      slots.removeAt(index);
    }
  }

  void updateSlot(int index, {String? start, String? end}) {
    final slot = slots[index];
    slots[index] = (start: start ?? slot.start, end: end ?? slot.end);
  }

  void addInstruction() {
    final text = instructionDraft.text.trim();
    if (text.isEmpty) {
      return;
    }
    instructions.add(text);
    instructionDraft.clear();
  }

  void removeInstruction(String instruction) =>
      instructions.remove(instruction);

  /// Records a picked photo. The picker itself lives in the view so this stays
  /// testable without a platform channel.
  void addPhoto(String path) => photoPaths.add(path);

  void removePhoto(String path) => photoPaths.remove(path);

  void setBasePrice(double value) => basePriceValue.value = value;

  void setSeasonPercent(double value) => seasonPercent.value = value;

  void selectBookingType(PartnerBookingType type) => bookingType.value = type;

  void selectCancellationPolicy(PartnerCancellationPolicy policy) =>
      cancellationPolicy.value = policy;

  void toggleSeasonDay(String key, {required bool offSeason}) {
    final target = offSeason ? offSeasonDays : seasonDays;
    if (target.contains(key)) {
      target.remove(key);
    } else {
      target.add(key);
    }
  }

  void selectDocument(int index) {
    selectedDocument.value = index;
    capturingLicence.value = false;
    capturedPreviewPath.value = '';
    step.value = OnboardingStep.identityCapture;
  }

  void openLicenceCapture() {
    capturingLicence.value = true;
    capturedPreviewPath.value = '';
    step.value = OnboardingStep.identityCapture;
  }

  /// Uploads the photo of the ID or licence (purpose "document"); it is
  /// attached to the partner application for the admin to review.
  Future<void> uploadDocument(String path) async {
    if (!documentConsent.value) {
      _snack(
        'Your agreement is needed',
        'Tick the box to agree before uploading.',
      );
      return;
    }
    capturedPreviewPath.value = path;
    isUploadingDocument.value = true;
    try {
      final result = await Get.find<MediaService>().upload(
        path,
        purpose: 'document',
      );
      final url = result is Map ? '${result['fileUrl'] ?? ''}' : '';
      if (url.isEmpty) {
        _snack('Upload failed', 'Please try again.');
        return;
      }
      if (capturingLicence.value) {
        _licenceDocumentUrl = url;
        isLicenceVerified.value = true;
      } else {
        _identityDocumentUrl = url;
        isIdentityVerified.value = true;
      }
      step.value = OnboardingStep.proof;
    } on ApiException catch (error) {
      _snack('Upload failed', error.message);
    } finally {
      isUploadingDocument.value = false;
    }
  }

  void onPanChanged() {
    panError.value = '';
    step.refresh();
  }

  void setPanDateOfBirth(DateTime date) {
    panDateOfBirth.value = date;
    panError.value = '';
  }

  /// Checks the PAN through the server (Cashfree Secure ID). On success the
  /// identity row is done and no ID photo is needed.
  Future<void> verifyPan() async {
    if (!canVerifyPan) return;
    // Checks unavailable: keep the number for the team to check.
    if (!panCheckAvailable.value) {
      unverifiedPan.value = panNumber.text.trim().toUpperCase();
      step.value = OnboardingStep.proof;
      return;
    }
    isVerifyingPan.value = true;
    panError.value = '';
    try {
      final result = await _partnerService.verifyPan(
        pan: panNumber.text.trim().toUpperCase(),
        name: panName.text.trim(),
        dateOfBirth: panDateOfBirth.value!,
      );
      if (isClosed) return;
      _applyIdentity(result);
      unverifiedPan.value = '';
      panDateOfBirth.value = null;
      step.value = OnboardingStep.proof;
      _snack('PAN verified', 'Your PAN is confirmed.');
    } on ApiException catch (error) {
      if (error.statusCode == 503) {
        // Not available right now: the number can still be saved for the
        // team to check.
        panCheckAvailable.value = false;
        panError.value =
            "PAN verification isn't available right now. Tap Save PAN and "
            'our team will check it.';
      } else {
        panError.value = error.message;
      }
    } finally {
      isVerifyingPan.value = false;
    }
  }

  /// Opens DigiLocker in the browser, where the partner signs in and agrees
  /// to share their Aadhaar. The result is collected when they come back.
  Future<void> startAadhaar() async {
    if (isStartingAadhaar.value) return;
    isStartingAadhaar.value = true;
    aadhaarError.value = '';
    try {
      final session = await _partnerService.startAadhaar();
      final url = Uri.tryParse('${session['url'] ?? ''}');
      if (url == null || !url.hasScheme) {
        aadhaarError.value =
            'DigiLocker could not be opened. Please try again.';
        return;
      }
      isAwaitingAadhaar.value = true;
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened) {
        isAwaitingAadhaar.value = false;
        aadhaarError.value =
            'DigiLocker could not be opened. Please try again.';
      }
    } on ApiException catch (error) {
      if (error.statusCode == 503) aadhaarCheckAvailable.value = false;
      aadhaarError.value = error.message;
    } finally {
      isStartingAadhaar.value = false;
    }
  }

  bool _checkingAadhaar = false;

  /// Collects the DigiLocker result. Called on return to the app and from
  /// the "I've shared it" button.
  Future<void> checkAadhaar() async {
    if (_checkingAadhaar) return;
    _checkingAadhaar = true;
    aadhaarError.value = '';
    try {
      final result = await _partnerService.completeAadhaar();
      if (isClosed) return;
      if (result['aadhaarPending'] == true) {
        aadhaarError.value =
            'Not finished yet. Complete the steps in DigiLocker, then come '
            'back here.';
        return;
      }
      isAwaitingAadhaar.value = false;
      _applyIdentity(result);
      if (isAadhaarVerified) {
        step.value = OnboardingStep.proof;
        _snack('Aadhaar verified', 'Your identity is confirmed.');
      }
    } on ApiException catch (error) {
      if (error.statusCode == 400) isAwaitingAadhaar.value = false;
      aadhaarError.value = error.message;
    } finally {
      _checkingAadhaar = false;
    }
  }

  /// "Use another ID instead" — the photo route for partners who don't
  /// want to use Aadhaar.
  void useAnotherId() {
    isAwaitingAadhaar.value = false;
    aadhaarError.value = '';
    step.value = OnboardingStep.identityType;
  }

  /// E.164 form of what's typed: the dial code plus the local digits.
  String get _fullPhone {
    final digits = phoneNumber.text.replaceAll(RegExp(r'\D'), '');
    return '+${dialCode.value}$digits';
  }

  bool get canSendOtp =>
      phoneNumber.text.replaceAll(RegExp(r'\D'), '').length >= 10 &&
      !isSendingOtp.value &&
      secondsUntilResend.value == 0;

  /// Texts a code to the typed number. Also used for "Resend".
  Future<void> sendPhoneOtp() async {
    if (!canSendOtp) {
      return;
    }
    isSendingOtp.value = true;
    otpError.value = '';
    try {
      final phone = _fullPhone;
      final result = await _authService.requestPhoneOtp(phone);
      _otpPhone = phone;
      phoneCode.clear();
      isOtpSent.value = true;
      _startResendCooldown(
        (result['resendAfterSeconds'] as num?)?.toInt() ?? 60,
      );
    } on ApiException catch (error) {
      // 409 (number on another account) and 429 (cooldown) read well as-is.
      otpError.value = error.message;
    } finally {
      isSendingOtp.value = false;
    }
  }

  /// Editing the number after a code was sent starts over.
  void onPhoneChanged() {
    if (isOtpSent.value && _fullPhone != _otpPhone) {
      isOtpSent.value = false;
      phoneCode.clear();
    }
    otpError.value = '';
    step.refresh();
  }

  Future<void> verifyPhoneOtp() async {
    final code = phoneCode.text.trim();
    if (code.length != 6 || isVerifyingOtp.value) {
      return;
    }
    isVerifyingOtp.value = true;
    otpError.value = '';
    try {
      await _authService.verifyPhone(phone: _otpPhone, code: code);
      _resendTicker?.cancel();
      secondsUntilResend.value = 0;
      isPhoneVerified.value = true;
      step.value = OnboardingStep.proof;
    } on ApiException catch (error) {
      otpError.value = error.message;
      phoneCode.clear();
    } finally {
      isVerifyingOtp.value = false;
    }
  }

  void _startResendCooldown(int seconds) {
    _resendTicker?.cancel();
    secondsUntilResend.value = seconds;
    _resendTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsUntilResend.value <= 1) {
        secondsUntilResend.value = 0;
        timer.cancel();
        return;
      }
      secondsUntilResend.value--;
    });
  }

  // ── Submit ──────────────────────────────────────────────────────────

  /// Backend listing type for each entry of [activityTypes]. Fresh-up rooms
  /// are sold as stays.
  static const _backendTypes = ['houseboat', 'adventure', 'stay', 'stay'];

  String get _backendType {
    final index = selectedActivityType.value;
    return index == null ? 'stay' : _backendTypes[index];
  }

  /// Sends the finished listing for review — or, for someone who isn't a
  /// partner yet, a partner application carrying the business, which goes
  /// live when an admin approves it.
  ///
  /// The TripTriva loader covers the screen until the server has answered
  /// (photo uploads included), so nothing else can be tapped meanwhile.
  Future<void> publish() async {
    if (isSubmitting.value) return;

    final problem = _validate();
    if (problem != null) {
      _snack('Check your details', problem);
      return;
    }

    isSubmitting.value = true;
    _PublishOutcome outcome;
    try {
      outcome = await TripLoader.during(_submit);
    } on ApiException catch (error) {
      _snack('Could not submit', friendlySubmitError(error.message));
      return;
    } finally {
      isSubmitting.value = false;
    }

    // Navigate only once the loader has closed: closing the wizard from
    // inside it would pop the loader instead.
    switch (outcome) {
      case _PublishOutcome.listingSubmitted:
        Get.back(result: true);
        _snack(
          'Submitted',
          'Your listing is under review. We will notify you once it is approved.',
        );
      case _PublishOutcome.applicationSent:
        Get.back(result: true);
        _snack(
          'Application sent',
          'We are reviewing your business. Once approved, it goes live for '
              'guests automatically.',
        );
      case _PublishOutcome.applicationPending:
        _snack(
          'Application in review',
          'Your partner application is still being reviewed. You can add '
              'listings once it is approved.',
        );
    }
  }

  /// The network part of [publish]; runs under the loader.
  Future<_PublishOutcome> _submit() async {
    final me = await _partnerService.getProfile();

    if (me['isPartner'] != true) {
      if ('${me['applicationStatus'] ?? 'none'}' == 'pending') {
        return _PublishOutcome.applicationPending;
      }
      await _applyToBecomePartner();
      return _PublishOutcome.applicationSent;
    }

    // An approval after sign-in isn't on the current access token yet;
    // a fresh one carries the partner role.
    await _authService.refreshSession();

    final imageUrls = await _uploadPhotos();
    await _partnerService.createListing(_listingPayload(imageUrls));

    _partnerService.clearCache();
    await _clearDraft();
    return _PublishOutcome.listingSubmitted;
  }

  Future<void> _applyToBecomePartner() async {
    // The business goes with the application: approval publishes it, so the
    // partner doesn't have to submit it again afterwards.
    final imageUrls = await _uploadPhotos();

    await _partnerService.apply({
      'listing': _listingPayload(imageUrls),
      'businessName': listingTitle.text.trim(),
      'listingTypes': [_backendType],
      'contactName': partnerNameField.text.trim(),
      'contactPhone': '+${dialCode.value}$_phoneDigits',
      'contactEmail': partnerEmailField.text.trim(),
      'addressLine': _addressLine,
      'city': city.text.trim(),
      'state': state.text.trim(),
      'pincode': pincode.text.trim(),
      'description': listingDescription.text.trim(),
      'pan': _applicationPan,
      'gstRegistered': gstRegistered.value == true,
      if (gstRegistered.value == true) 'gstin': _gstin,
      if (gstRegistered.value == true) 'gstState': gstStateCode.value,
      // A verified Aadhaar is the ID; otherwise the photo of another ID.
      if (!isAadhaarVerified) 'identityDocumentType': ?_identityDocumentType,
      'documentUrls': [
        if (!isAadhaarVerified && _identityDocumentUrl.isNotEmpty)
          _identityDocumentUrl,
        if (_licenceDocumentUrl.isNotEmpty) _licenceDocumentUrl,
      ],
      'documentConsent': documentConsent.value,
    });

    await _clearDraft();
  }

  /// Photos go up first: a listing may only reference the partner's own uploads.
  Future<List<String>> _uploadPhotos() async {
    final media = Get.find<MediaService>();
    final urls = <String>[];
    for (final path in photoPaths) {
      final result = await media.upload(path, purpose: 'listing');
      final url = result is Map ? result['fileUrl'] : null;
      if (url is String && url.isNotEmpty) urls.add(url);
    }
    return urls;
  }

  String? get _identityDocumentType {
    final index = selectedDocument.value;
    return index == null ? null : identityDocuments[index];
  }

  String get _addressLine => [
    addressLine1.text,
    addressLine2.text,
  ].map((line) => line.trim()).where((line) => line.isNotEmpty).join(', ');

  /// Mirrors the backend's rules so the partner gets a clear message before
  /// anything is uploaded.
  String? _validate() {
    final title = listingTitle.text.trim();
    if (title.length < 5) {
      return 'The listing name needs at least 5 characters.';
    }
    if (listingDescription.text.trim().length < 20) {
      return 'The description needs at least 20 characters.';
    }
    if (city.text.trim().length < 2) return 'Enter the city.';
    if (state.text.trim().isEmpty) return 'Enter the state.';
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pincode.text.trim())) {
      return 'Enter a 6-digit PIN code.';
    }
    if (basePriceValue.value <= 0) return 'Set a base price.';
    if (listingDescription.text.trim().length > descriptionMaxLength) {
      return 'Keep the description under $descriptionMaxLength characters.';
    }
    if (partnerNameField.text.trim().isEmpty) return 'Enter your name.';
    if (!isValidEmail(partnerEmailField.text)) {
      return 'Enter a valid email address, like name@example.com.';
    }
    if (_phoneDigits.length < 10) {
      return 'Enter your 10-digit mobile number.';
    }
    return null;
  }

  /// The server names fields ("contactPhone must be…"); say it in plain words.
  static String friendlySubmitError(String message) {
    final m = message.toLowerCase();
    if (m.contains('pincode'))
      return 'Enter a 6-digit PIN code in your address.';
    if (m.contains('contactphone'))
      return 'Check your mobile number: 10 digits.';
    if (m.contains('contactemail')) {
      return 'Enter a valid email address, like name@example.com.';
    }
    if (m.contains('contactname')) return 'Enter your name.';
    if (m.contains('city')) return 'Enter the city in your address.';
    if (m.contains('state')) return 'Enter the state in your address.';
    if (m.contains('description')) {
      return 'Keep the description under $descriptionMaxLength characters.';
    }
    if (m.contains('businessname')) return 'Check the listing name.';
    return message;
  }

  /// Longest description an application accepts (the server's limit).
  static const descriptionMaxLength = 1000;

  /// The mobile number without spaces or dashes — what was verified.
  String get _phoneDigits => phoneNumber.text.replaceAll(RegExp(r'\D'), '');

  static bool isValidEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(value.trim());

  Map<String, dynamic> _listingPayload(List<String> imageUrls) {
    final slotTimes = slots
        .map((slot) => (start: _to24h(slot.start), end: _to24h(slot.end)))
        .where((slot) => slot.start != null && slot.end != null)
        .toList();

    return {
      'type': _backendType,
      'title': listingTitle.text.trim(),
      'description': listingDescription.text.trim(),
      'address': _addressLine,
      'city': city.text.trim(),
      'state': state.text.trim(),
      'pincode': pincode.text.trim(),
      'basePrice': basePriceValue.value,
      'discountPercent': 0,
      'maxGuests': guests.value,
      'bedrooms': bedrooms.value,
      'beds': beds.value,
      'bathrooms': bathrooms.value,
      ..._coordinates,
      if (imageUrls.isNotEmpty) 'coverImage': imageUrls.first,
      'images': imageUrls,
      'amenities': selectedFacilities.toList(),
      'houseRules': instructions.toList(),
      'cancellationPolicy': cancellationPolicy.value.name,
      // The first slot's window, as the listing's check-in/out times.
      if (slotTimes.isNotEmpty) 'checkInTime': slotTimes.first.start,
      if (slotTimes.isNotEmpty) 'checkOutTime': slotTimes.first.end,
      // Houseboats are booked by slot (Day Trip, Overnight, Night Stay):
      // guests pick one, and only a slot that runs overnight pays stay GST.
      if (_backendType == 'houseboat' && slotTimes.isNotEmpty)
        'slots': [
          for (final slot in slotTimes)
            {'startTime': slot.start, 'endTime': slot.end},
        ],
    };
  }

  /// "09 : 30 PM" → "21:30"; null for the untouched "00 : 00 AM" placeholder
  /// or anything unparseable.
  static String? _to24h(String value) {
    final match = RegExp(
      r'^(\d{1,2})\s*:\s*(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(value.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final pm = match.group(3)!.toUpperCase() == 'PM';
    if (hour == 0 && minute == 0 && !pm) return null;
    if (hour > 12 || minute > 59) return null;
    if (hour == 12) hour = 0;
    if (pm) hour += 12;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  void _snack(String title, String message) =>
      Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
}
