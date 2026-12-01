import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/partner_booking.dart';

/// The partner's "Today's Bookings" covers guests arriving today and
/// bookings that came in today.
void main() {
  String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}T00:00:00Z';

  PartnerBooking booking({required DateTime date, DateTime? createdAt}) =>
      PartnerBooking.fromJson({
        'id': 'b1',
        'listingTitle': 'Lake stay',
        'date': day(date),
        'createdAt': createdAt?.toUtc().toIso8601String(),
        'status': 'confirmed',
      });

  final now = DateTime.now();

  test('a guest arriving today', () {
    final b = booking(date: now, createdAt: now.subtract(const Duration(days: 5)));
    expect(b.isToday, isTrue);
    expect(b.bookedToday, isFalse);
  });

  test('a booking made today for a later date', () {
    final b = booking(date: now.add(const Duration(days: 9)), createdAt: now);
    expect(b.isToday, isFalse);
    expect(b.bookedToday, isTrue);
  });

  test('an older booking for another day is neither', () {
    final b = booking(
      date: now.add(const Duration(days: 9)),
      createdAt: now.subtract(const Duration(days: 3)),
    );
    expect(b.isToday, isFalse);
    expect(b.bookedToday, isFalse);
  });

  test('createdAt survives the listing-type copy', () {
    final b = booking(date: now.add(const Duration(days: 2)), createdAt: now)
        .withListingType('stay');
    expect(b.bookedToday, isTrue);
  });
}
