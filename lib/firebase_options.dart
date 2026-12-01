import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

/// The TripTriva Firebase project, used only for phone notifications (FCM).
///
/// Fill these in from the Firebase console → Project settings → General →
/// "Your apps" (one Android app, one iOS app). They identify the app to
/// Firebase and ship inside it; they are not secrets.
///
/// Until they're filled in, the app runs normally without phone
/// notifications (the in-app notification list still works).
abstract final class FirebaseConfig {
  static const _projectId = 'triptriva-a16df';
  static const _messagingSenderId = '434088841530';

  static const _androidApiKey = 'AIzaSyAvIip8JiQvdtzlv_jfyT42bXGWGIifSDk';
  static const _androidAppId = '1:434088841530:android:afe929fc4a917e936c0003';

  static const _iosApiKey = 'AIzaSyDLk6chzDUN2FUFgMF24wD6D8TITViCZ7c';
  static const _iosAppId = '1:434088841530:ios:64569492c06dc1946c0003';
  static const _iosBundleId = 'com.triptrivia.tripTrivia';

  /// Options for this phone, or null while the project isn't set up.
  static FirebaseOptions? get currentPlatform {
    if (_projectId.isEmpty || _messagingSenderId.isEmpty) return null;
    if (Platform.isAndroid && _androidAppId.isNotEmpty && _androidApiKey.isNotEmpty) {
      return const FirebaseOptions(
        apiKey: _androidApiKey,
        appId: _androidAppId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
      );
    }
    if (Platform.isIOS && _iosAppId.isNotEmpty && _iosApiKey.isNotEmpty) {
      return const FirebaseOptions(
        apiKey: _iosApiKey,
        appId: _iosAppId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        iosBundleId: _iosBundleId,
      );
    }
    return null;
  }
}
