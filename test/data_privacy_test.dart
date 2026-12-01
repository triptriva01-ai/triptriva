import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/data/providers/api_client.dart';
import 'package:trip_trivia/app/data/providers/token_store.dart';
import 'package:trip_trivia/app/data/services/app_mode.dart';
import 'package:trip_trivia/app/data/services/profile_service.dart';
import 'package:trip_trivia/app/modules/account_settings/bindings/account_settings_bindings.dart';
import 'package:trip_trivia/app/modules/account_settings/constants/data_privacy_constants.dart';
import 'package:trip_trivia/app/modules/account_settings/views/data_privacy_view.dart';
import 'package:trip_trivia/app/routes/app_pages.dart';

/// Profile → Data Control & Privacy, including deleting the account.
class _Profile extends ProfileService {
  List<String> blockers = const [];
  var deleted = 0;

  @override
  Future<dynamic> checkAccountDeletion() async => {
    'canDelete': blockers.isEmpty,
    'blockers': blockers,
  };

  @override
  Future<dynamic> deleteAccount() async => deleted++;
}

void main() {
  late _Profile profile;

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);

    // Sign-out writes to secure storage; give it an in-memory store.
    FlutterSecureStorage.setMockInitialValues({});
    final tokens = Get.put(TokenStore());
    Get.put(ApiClient(tokenStore: tokens));
    profile = Get.put<ProfileService>(_Profile()) as _Profile;

    await tester.pumpWidget(
      GetMaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        initialRoute: '/home',
        getPages: [
          GetPage(
            name: '/home',
            page: () => const Scaffold(body: Text('home')),
          ),
          GetPage(
            name: Routes.SIGN_IN,
            page: () => const Scaffold(body: Text('sign in')),
          ),
          GetPage(
            name: Routes.DATA_PRIVACY,
            page: () => const DataPrivacyView(),
            binding: DataPrivacyBinding(),
          ),
          GetPage(
            name: Routes.DELETE_ACCOUNT,
            page: () => const DeleteAccountView(),
            binding: DataPrivacyBinding(),
          ),
        ],
      ),
    );
    Get.toNamed(Routes.DATA_PRIVACY);
    await tester.pumpAndSettle();
  }

  Future<void> tapDelete(WidgetTester tester) async {
    final row = find.text(DataPrivacyStrings.deleteAccount);
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  for (final (name, size, scale) in [
    ('a regular phone', const Size(390, 844), 1.0),
    ('a small phone with large text', const Size(320, 568), 1.3),
  ]) {
    testWidgets('shows terms, privacy policy and delete account on $name', (
      tester,
    ) async {
      await open(tester, size: size, scale: scale);
      for (final text in [
        DataPrivacyStrings.terms,
        DataPrivacyStrings.privacyPolicy,
        DataPrivacyStrings.deleteAccount,
      ]) {
        await tester.scrollUntilVisible(
          find.text(text),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(text), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('says what to settle first instead of deleting', (tester) async {
    await open(tester);
    profile.blockers = [
      'You have an upcoming trip. Cancel it from Reservations first.',
    ];
    await tapDelete(tester);

    expect(find.text(DataPrivacyStrings.blockedTitle), findsOneWidget);
    expect(find.textContaining('upcoming trip'), findsOneWidget);
    expect(find.byType(DeleteAccountView), findsNothing);
    expect(profile.deleted, 0);
  });

  testWidgets('deletes only after DELETE is typed, then signs out', (
    tester,
  ) async {
    await open(tester);
    AppMode.side.value = AppSide.partner;
    await tapDelete(tester);
    expect(find.byType(DeleteAccountView), findsOneWidget);

    final button = find.widgetWithText(
      FilledButton,
      DataPrivacyStrings.confirmButton,
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    final box = find.byType(TextField, skipOffstage: false);
    await tester.scrollUntilVisible(
      box,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.enterText(box, 'delete');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(profile.deleted, 1);
    expect(Get.find<TokenStore>().isLoggedIn, isFalse);
    expect(AppMode.side.value, AppSide.traveller);
    expect(find.text('sign in'), findsOneWidget);
    // Let the confirmation snackbar run out.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
