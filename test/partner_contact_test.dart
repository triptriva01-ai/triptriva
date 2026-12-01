import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/booking_detail.dart';

/// The host's phone comes from GET /api/bookings/{id}/partner-contact, only
/// from 24 hours before the trip.
void main() {
  test('before the window: no phone, says when it opens', () {
    final opens = DateTime.now().add(const Duration(days: 3));
    final contact = PartnerContact.fromJson({
      'available': false,
      'name': 'my resort',
      'availableFrom': opens.toUtc().toIso8601String(),
      'reason': 'You can call the host from 8 Dec, 2:00 pm, 24 hours before your trip.',
    });
    expect(contact.available, isFalse);
    expect(contact.phone, isEmpty);
    expect(contact.opensLater, isTrue);
    expect(contact.opensLabel, isNotEmpty);
  });

  test('inside the window: the phone to dial', () {
    final contact = PartnerContact.fromJson({
      'available': true,
      'name': 'my resort',
      'phone': '+919656458062',
      'availableFrom': DateTime.now()
          .subtract(const Duration(hours: 2))
          .toUtc()
          .toIso8601String(),
    });
    expect(contact.available, isTrue);
    expect(contact.phone, '+919656458062');
    expect(contact.opensLater, isFalse);
  });

  test('cancelled: not available and not opening later', () {
    final contact = PartnerContact.fromJson({
      'available': false,
      'name': 'my resort',
      'reason': 'This booking was cancelled.',
      'availableFrom': DateTime.now()
          .subtract(const Duration(days: 1))
          .toUtc()
          .toIso8601String(),
    });
    expect(contact.opensLater, isFalse);
    expect(contact.reason, 'This booking was cancelled.');
  });
}
