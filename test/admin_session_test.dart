import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/user.dart';
import 'package:trip_trivia/app/routes/admin_guard.dart';
import 'package:trip_trivia/app/routes/app_pages.dart';

/// The app decides "admin panel or Home" only from the server's
/// `canAccessAdminPanel` (GET /api/auth/me) — no admin email in the app.
void main() {
  User user(String id, {String role = 'normal', bool? flag}) => User(
    id: id,
    name: id,
    email: '$id@example.com',
    role: role,
    canAccessAdminPanel: flag,
  );

  setUp(AdminSession.clear);

  test('the server saying yes opens the admin panel', () {
    AdminSession.remember(user('admin', role: 'admin', flag: true));
    expect(AdminSession.isAdmin, isTrue);
    expect(AdminSession.landingRoute(), Routes.ADMIN_REVENUE);
  });

  test('the admin role alone is not enough', () {
    AdminSession.remember(user('other-admin', role: 'admin', flag: false));
    expect(AdminSession.isAdmin, isFalse);
    expect(AdminSession.landingRoute(), Routes.HOME);
  });

  test('a later profile response without the flag keeps the answer', () {
    AdminSession.remember(user('admin', role: 'admin', flag: true));
    AdminSession.remember(user('admin', role: 'admin'));
    expect(AdminSession.isAdmin, isTrue);
  });

  test("another account never inherits the previous one's answer", () {
    AdminSession.remember(user('admin', role: 'admin', flag: true));
    AdminSession.remember(user('guest'));
    expect(AdminSession.isAdmin, isFalse);
  });

  test('switching from a partner to the admin lands on the admin panel', () {
    AdminSession.remember(user('partner', role: 'partner', flag: false));
    AdminSession.remember(user('admin', role: 'admin', flag: true));
    expect(AdminSession.landingRoute(), Routes.ADMIN_REVENUE);
  });

  test('json without the flag reads as unknown', () {
    final parsed = User.fromJson({'id': 'x', 'name': 'x', 'role': 'admin'});
    expect(parsed.canAccessAdminPanel, isNull);
    final fromMe = User.fromJson({
      'id': 'x',
      'name': 'x',
      'role': 'admin',
      'canAccessAdminPanel': true,
    });
    expect(fromMe.canAccessAdminPanel, isTrue);
  });
}
