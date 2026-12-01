import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/data/models/partner_activity.dart';
import 'package:trip_trivia/app/data/providers/api_client.dart';
import 'package:trip_trivia/app/data/providers/token_store.dart';
import 'package:trip_trivia/app/data/services/partner_service.dart';
import 'package:trip_trivia/app/modules/partner_edit_listing/bindings/edit_listing_binding.dart';
import 'package:trip_trivia/app/modules/partner_edit_listing/controllers/edit_listing_controller.dart';
import 'package:trip_trivia/app/modules/partner_edit_listing/views/edit_listing_view.dart';

/// Tapping a business on My Business opens all of its details for editing.
class _Partners extends PartnerService {
  final updates = <(String, Map<String, dynamic>)>[];

  @override
  Future<dynamic> updateListing(String id, Map<String, dynamic> body) async {
    updates.add((id, body));
    return body;
  }
}

void main() {
  final listing = PartnerActivity.fromJson({
    'id': 'L1',
    'status': 'accepted',
    'type': 'houseboat',
    'title': 'Lake Breeze Houseboat',
    'description': 'A quiet two-bedroom houseboat on Vembanad lake.',
    'address': 'Finishing Point',
    'city': 'Alappuzha',
    'state': 'Kerala',
    'pincode': '688001',
    'basePrice': 8500,
    'maxGuests': 4,
    'bedrooms': 2,
    'beds': 2,
    'bathrooms': 1,
    'coverImage': '/media/listings/a.jpg',
    'images': ['/media/listings/a.jpg', '/media/listings/b.jpg'],
    'amenities': ['Wifi', 'Kayak'],
    'houseRules': ['No smoking'],
    'checkInTime': '12:00',
    'checkOutTime': '09:00',
    'cancellationPolicy': 'moderate',
  });

  late _Partners partners;

  Future<void> open(WidgetTester tester, Size size, double scale) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);

    final tokens = Get.put(TokenStore());
    Get.put(ApiClient(tokenStore: tokens));
    partners = Get.put<PartnerService>(_Partners()) as _Partners;

    await tester.pumpWidget(
      GetMaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(),
        getPages: [
          GetPage(
            name: '/edit',
            page: () => const EditListingView(),
            binding: EditListingBinding(),
          ),
        ],
      ),
    );
    Get.toNamed('/edit', arguments: listing);
    await tester.pumpAndSettle();
  }

  for (final (name, size, scale) in [
    ('a regular phone', const Size(390, 844), 1.0),
    ('a small phone with large text', const Size(320, 568), 1.3),
  ]) {
    testWidgets('shows the business filled in on $name', (tester) async {
      await open(tester, size, scale);
      final controller = Get.find<EditListingController>();

      expect(controller.title.text, 'Lake Breeze Houseboat');
      expect(controller.city.text, 'Alappuzha');
      expect(controller.price.text, '8500');
      expect(controller.type.value, 'houseboat');
      expect(controller.photos, hasLength(2));
      expect(controller.facilities, containsAll(['Wifi', 'Kayak']));
      expect(controller.policy.value, 'moderate');
      expect(tester.takeException(), isNull);

      // Every section scrolls into view without overflowing.
      await tester.dragUntilVisible(
        find.text('House rules'),
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('saving sends the edited details', (tester) async {
    await open(tester, const Size(390, 844), 1);
    final controller = Get.find<EditListingController>();

    controller.title.text = 'Lake Breeze Premium Houseboat';
    controller.price.text = '9000';
    controller.toggleFacility('Kayak');
    controller.makeCover(1);
    await tester.pump();
    expect(controller.hasChanges, isTrue);

    await controller.save();
    await tester.pumpAndSettle();
    // Let the confirmation snackbar run out.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(partners.updates, hasLength(1));
    final (id, body) = partners.updates.single;
    expect(id, 'L1');
    expect(body['title'], 'Lake Breeze Premium Houseboat');
    expect(body['basePrice'], 9000);
    expect(body['amenities'], ['Wifi']);
    expect(body['coverImage'], '/media/listings/b.jpg');
    expect(body['images'], ['/media/listings/b.jpg', '/media/listings/a.jpg']);
    expect(body['checkInTime'], '12:00');
    expect(body['cancellationPolicy'], 'moderate');
  });

  testWidgets('a short name is refused before anything is sent', (
    tester,
  ) async {
    await open(tester, const Size(390, 844), 1);
    final controller = Get.find<EditListingController>();
    controller.title.text = 'Boat';
    await controller.save();
    await tester.pumpAndSettle();
    // Let the confirmation snackbar run out.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(partners.updates, isEmpty);
  });
}
