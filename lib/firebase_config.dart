import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase settings, compiled into the app from `.env` with
/// `--dart-define-from-file=.env`. None of these are secrets: they identify
/// the Firebase project, and access is controlled by the security rules.
///
/// While they are empty the app runs without Firebase and keeps everything
/// on the device only.
class FirebaseConfig {
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static const androidApiKey =
      String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');

  static const iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  /// OAuth "Web client" ID from Google Cloud. Android needs it to get an
  /// ID token that Firebase Auth accepts.
  static const googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  /// OAuth "iOS client" ID (CLIENT_ID in GoogleService-Info.plist).
  static const googleIosClientId =
      String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static String? _orNull(String v) => v.isEmpty ? null : v;

  /// Options for the current platform, or null when this build has no
  /// Firebase configuration.
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb || projectId.isEmpty) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (androidApiKey.isEmpty || androidAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: androidApiKey,
          appId: androidAppId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          storageBucket: _orNull(storageBucket),
        );
      case TargetPlatform.iOS:
        if (iosApiKey.isEmpty || iosAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: iosApiKey,
          appId: iosAppId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          storageBucket: _orNull(storageBucket),
          iosClientId: _orNull(googleIosClientId),
          iosBundleId: _orNull(iosBundleId),
        );
      default:
        return null;
    }
  }

  static String? get googleClientId =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? _orNull(googleIosClientId)
          : null;

  static String? get googleServerClientId => _orNull(googleWebClientId);
}
