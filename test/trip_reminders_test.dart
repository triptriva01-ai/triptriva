import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/booking_detail.dart';
import 'package:trip_trivia/app/data/services/trip_reminders.dart';

/// When a booking reminder rings.
void main() {
  final now = DateTime(2026, 11, 29, 15, 0);

  test('9 am the day before a trip next week', () {
    final at = TripReminders.reminderTime(DateTime(2026, 12, 8, 10, 30), now: now);
    expect(at, DateTime(2026, 12, 7, 9, 0));
  });

  test('2 hours before when 9 am the day before has passed', () {
    final at = TripReminders.reminderTime(DateTime(2026, 11, 30, 11, 0), now: now);
    expect(at, DateTime(2026, 11, 30, 9, 0));
  });

  test('none when the trip is about to start', () {
    expect(
      TripReminders.reminderTime(DateTime(2026, 11, 29, 16, 30), now: now),
      isNull,
    );
  });

  test('a booking starts at its slot time, else at noon', () {
    final withSlot = BookingDetail.fromJson({
      'id': 'b1',
      'date': '2026-12-08T00:00:00Z',
      'listing': {'title': 'Lake', 'slotStartTime': '06:30'},
    });
    expect(withSlot.startsAt, DateTime(2026, 12, 8, 6, 30));

    final stay = BookingDetail.fromJson({
      'id': 'b2',
      'date': '2026-12-08T00:00:00Z',
      'listing': {'title': 'Stay'},
    });
    expect(stay.startsAt, DateTime(2026, 12, 8, 12, 0));
  });
}
