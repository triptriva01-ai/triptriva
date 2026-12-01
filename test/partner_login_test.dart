import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/data/models/user.dart';
import 'package:trip_trivia/app/data/providers/api_client.dart';
import 'package:trip_trivia/app/data/providers/token_store.dart';
import 'package:trip_trivia/app/data/services/app_mode.dart';
import 'package:trip_trivia/app/data/services/apple_auth_service.dart';
import 'package:trip_trivia/app/data/services/auth_service.dart';
import 'package:trip_trivia/app/data/services/google_auth_service.dart';
import 'package:trip_trivia/app/modules/sign_in/constants/sign_in_constants.dart';
import 'package:trip_trivia/app/modules/sign_in/controllers/sign_in_controller.dart';
import 'package:trip_trivia/app/modules/sign_in/views/sign_in_view.dart';
import 'package:trip_trivia/app/modules/sign_in/widgets/sign_in_body.dart';
import 'package:trip_trivia/app/routes/admin_guard.dart';
import 'package:trip_trivia/app/routes/app_pages.dart';

/// Partners can sign in straight to the partner app, and the app reopens on
/// whichever side was used last.
void main() {
  tearDown(() {
    AppMode.side.value = AppSide.traveller;
    AdminSession.clear();
    Get.reset();
  });

  group('landing after sign-in', () {
    const partner = User(
      id: 'p',
      name: 'P',
      email: 'p@example.com',
      role: 'partner',
    );
    const traveller = User(id: 't', name: 'T');

    test('traveller side opens Home', () {
      AdminSession.remember(partner);
      expect(AdminSession.landingRoute(), Routes.HOME);
    });

    test(
      'a traveller without a name or email completes their profile first',
      () {
        AdminSession.remember(traveller); // no email
        expect(AdminSession.landingRoute(), Routes.COMPLETE_PROFILE);
        AdminSession.remember(
          const User(id: 'n', name: '', email: 'n@example.com'),
        );
        expect(AdminSession.landingRoute(), Routes.COMPLETE_PROFILE);
      },
    );

    test('partner side opens the dashboard for an approved partner', () {
      AppMode.side.value = AppSide.partner;
      AdminSession.remember(partner);
      expect(AdminSession.landingRoute(), Routes.PARTNER_DASHBOARD);
    });

    test('partner side opens the welcome page for anyone else', () {
      AppMode.side.value = AppSide.partner;
      AdminSession.remember(traveller);
      expect(AdminSession.landingRoute(), Routes.PARTNER_START);
    });

    test('the admin always opens the admin panel', () {
      AppMode.side.value = AppSide.partner;
      AdminSession.remember(
        const User(
          id: 'a',
          name: 'A',
          role: 'admin',
          canAccessAdminPanel: true,
        ),
      );
      expect(AdminSession.landingRoute(), Routes.ADMIN_REVENUE);
    });
  });

  for (final (name, size, scale) in [
    ('a regular phone', const Size(390, 844), 1.0),
    ('a small phone with large text', const Size(320, 568), 1.3),
  ]) {
    testWidgets('login switches between traveller and partner on $name', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final tokens = Get.put(TokenStore());
      Get.put(ApiClient(tokenStore: tokens));
      Get.put(AuthService());
      Get.put(GoogleAuthService());
      Get.put(AppleAuthService());
      Get.put(SignInController());

      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const SignInView(),
        ),
      );

      expect(find.text(SignInStrings.loginTitle), findsOneWidget);
      expect(find.text(SignInStrings.partnerLoginTitle), findsNothing);

      await tester.ensureVisible(find.byType(SideSwitchLink));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SideSwitchLink));
      await tester.pumpAndSettle();

      expect(AppMode.side.value, AppSide.partner);
      expect(find.text(SignInStrings.partnerLoginTitle), findsOneWidget);
      expect(find.text('PARTNER'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byType(SideSwitchLink));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SideSwitchLink));
      await tester.pumpAndSettle();
      expect(AppMode.side.value, AppSide.traveller);
      expect(find.text(SignInStrings.loginTitle), findsOneWidget);
    });
  }
}
