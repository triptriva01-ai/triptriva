import 'package:get/get.dart';

import '../constants/api_endpoints.dart';
import '../providers/api_client.dart';

/// PAX selection & pricing page — `PAX & Pricing` sheet (Page 7).
class PricingService extends GetxService {
  final ApiClient _api = Get.find<ApiClient>();

  /// Dynamic pricing. Params: slotId, pax, date, and a stay's checkOutDate.
  /// Returns: basePrice, discountedPrice, couponDiscount, finalAmount.
  Future<dynamic> getPricing(
    String listingId, {
    String? slotId,
    required int pax,
    required String date,
    String? checkOutDate,
    String? couponCode,
  }) => _api.getRequest(
    PricingEndpoints.pricing(listingId),
    query: {
      'slotId': ?slotId,
      'pax': pax,
      'date': date,
      'checkOutDate': ?checkOutDate,
      'couponCode': ?couponCode,
    },
  );

  Future<dynamic> validateCoupon({
    required String couponCode,
    required String listingId,
    required num amount,
  }) => _api.postRequest(
    PricingEndpoints.validateCoupon,
    body: {'couponCode': couponCode, 'listingId': listingId, 'amount': amount},
  );

  Future<dynamic> getCoupons({String? listingId}) => _api.getRequest(
    PricingEndpoints.coupons,
    query: {'listingId': listingId},
  );

  Future<dynamic> initiateBooking({
    required String listingId,
    String? slotId,
    required String date,
    String? checkOutDate,
    required int pax,
    String? couponCode,
  }) => _api.postRequest(
    PricingEndpoints.initiateBooking,
    body: {
      'listingId': listingId,
      'slotId': ?slotId,
      'date': date,
      'checkOutDate': ?checkOutDate,
      'pax': pax,
      'couponCode': ?couponCode,
    },
  );
}
