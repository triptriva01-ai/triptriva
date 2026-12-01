import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/admin_models.dart';

/// Support queries as the admin screen reads them from GET /api/admin/support.
void main() {
  test('a traveller query with contact details', () {
    final q = SupportQuery.fromJson({
      'id': 'q1',
      'message': 'My refund has not arrived.',
      'status': 'new',
      'createdAt': '2026-11-28T18:30:00Z',
      'senderName': 'Abhijith',
      'senderEmail': 'a@example.com',
      'senderPhone': '+919000000000',
      'senderRole': 'normal',
      'senderDeleted': false,
      'platform': 'android',
    });
    expect(q.senderLabel, 'Abhijith');
    expect(q.roleLabel, 'Traveller');
    expect(q.isResolved, isFalse);
    expect(q.senderEmail, 'a@example.com');
  });

  test('a partner query, resolved', () {
    final q = SupportQuery.fromJson({
      'id': 'q2',
      'message': 'Payout question',
      'status': 'resolved',
      'senderRole': 'partner',
      'senderName': 'sss',
    });
    expect(q.roleLabel, 'Partner');
    expect(q.isResolved, isTrue);
  });

  test('a query from an account that was deleted', () {
    final q = SupportQuery.fromJson({
      'id': 'q3',
      'message': 'Help',
      'status': 'new',
      'senderDeleted': true,
    });
    expect(q.senderLabel, 'Deleted account');
    expect(q.roleLabel, isEmpty);
  });
}
