import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/data/providers/api_client.dart';
import 'package:trip_trivia/app/data/providers/api_exception.dart';
import 'package:trip_trivia/app/data/providers/offline_cache.dart';
import 'package:trip_trivia/app/data/providers/token_store.dart';
import 'package:trip_trivia/app/data/services/booking_service.dart';
import 'package:trip_trivia/app/modules/reservations/controllers/reservations_controller.dart';

/// Without a connection the app used to show a made-up "Fahad" profile and
/// no reservations. It now shows the signed-in account and its saved
/// bookings, and keeps nothing once signed out.
class _Bookings extends BookingService {
  Object? reply;

  @override
  Future<dynamic> getBookings({Map<String, dynamic>? query}) async {
    final answer = reply;
    if (answer is ApiException) throw answer;
    return answer;
  }
}

void main() {
  late Directory folder;
  late OfflineCache cache;

  const offline = ApiException(message: 'No internet connection');
  Map<String, dynamic> booking(String id, String date) => {
    'id': id,
    'bookingId': 'TT$id',
    'listingName': 'Stay $id',
    'date': '${date}T00:00:00Z',
    'status': 'confirmed',
  };

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('offline_cache_test');
    cache = await OfflineCache(folder).init();
    Get.put<OfflineCache>(cache);
    final tokens = Get.put<TokenStore>(TokenStore());
    Get.put<ApiClient>(ApiClient(tokenStore: tokens));
  });

  tearDown(() async {
    Get.reset();
    await folder.delete(recursive: true);
  });

  test('remembers the signed-in user across restarts', () async {
    await cache.saveUser({'id': 'u1', 'name': 'Asha', 'email': 'a@x.in'});
    final reopened = await OfflineCache(folder).init();
    expect(reopened.user?.name, 'Asha');
  });

  test('another account signing in wipes the previous one', () async {
    await cache.saveUser({'id': 'u1', 'name': 'Asha'});
    await cache.write(ReservationsController.cacheKey, [
      booking('1', '2026-12-01'),
    ]);
    await cache.saveUser({'id': 'u2', 'name': 'Ravi'});
    expect(cache.user?.name, 'Ravi');
    expect(await cache.read(ReservationsController.cacheKey), isNull);
  });

  test('signing out keeps nothing', () async {
    await cache.saveUser({'id': 'u1', 'name': 'Asha'});
    await cache.write(ReservationsController.cacheKey, [
      booking('1', '2026-12-01'),
    ]);
    await Get.find<TokenStore>().clear();
    expect(cache.user, isNull);
    expect(await cache.read(ReservationsController.cacheKey), isNull);
  });

  test('reservations fall back to the saved list when offline', () async {
    final service = Get.put<BookingService>(_Bookings());
    (service as _Bookings).reply = {
      'items': [booking('1', '2026-12-01'), booking('2', '2026-12-05')],
    };
    final online = ReservationsController();
    await online.loadBookings();
    expect(online.bookings, hasLength(2));
    expect(online.isOffline.value, isFalse);

    service.reply = offline;
    final controller = ReservationsController();
    await controller.loadBookings();
    expect(controller.bookings.map((b) => b.id), ['1', '2']);
    expect(controller.isOffline.value, isTrue);

    // The day filter still works on the saved copy.
    controller.dateFilter.value = DateTime(2026, 12, 5);
    await controller.loadBookings();
    expect(controller.bookings.map((b) => b.id), ['2']);

    online.searchController.dispose();
    controller.searchController.dispose();
  });

  test('a server refusal does not show saved bookings', () async {
    final service = Get.put<BookingService>(_Bookings()) as _Bookings;
    await cache.write(ReservationsController.cacheKey, [
      booking('1', '2026-12-01'),
    ]);
    service.reply = const ApiException(message: 'Forbidden', statusCode: 403);
    final controller = ReservationsController();
    await controller.loadBookings();
    expect(controller.bookings, isEmpty);
    expect(controller.isOffline.value, isFalse);
    controller.searchController.dispose();
  });
}
