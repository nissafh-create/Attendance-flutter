import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBgbm0WS79O-9hcDef9QOK-TlIx2Dursr8',
    appId: '1:549831642337:web:aa0540f9e58db30a6e7ba0',
    messagingSenderId: '549831642337',
    projectId: 'attendance-flutter-e2399',
    authDomain: 'attendance-flutter-e2399.firebaseapp.com',
    storageBucket: 'attendance-flutter-e2399.firebasestorage.app',
    measurementId: 'G-DV90YTZZZD',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDGw2X-VqM-zv8HGvfxxboncI91j-hDHGw',
    appId: '1:549831642337:android:9c18bbbc446e0e416e7ba0',
    messagingSenderId: '549831642337',
    projectId: 'attendance-flutter-e2399',
    storageBucket: 'attendance-flutter-e2399.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBgbm0WS79O-9hcDef9QOK-TlIx2Dursr8',
    appId: '1:549831642337:ios:aa0540f9e58db30a6e7ba0',
    messagingSenderId: '549831642337',
    projectId: 'attendance-flutter-e2399',
    storageBucket: 'attendance-flutter-e2399.firebasestorage.app',
    iosBundleId: 'mobile.attendance',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBgbm0WS79O-9hcDef9QOK-TlIx2Dursr8',
    appId: '1:549831642337:ios:aa0540f9e58db30a6e7ba0',
    messagingSenderId: '549831642337',
    projectId: 'attendance-flutter-e2399',
    storageBucket: 'attendance-flutter-e2399.firebasestorage.app',
    iosBundleId: 'mobile.attendance',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBgbm0WS79O-9hcDef9QOK-TlIx2Dursr8',
    appId: '1:549831642337:web:aa0540f9e58db30a6e7ba0',
    messagingSenderId: '549831642337',
    projectId: 'attendance-flutter-e2399',
    authDomain: 'attendance-flutter-e2399.firebaseapp.com',
    storageBucket: 'attendance-flutter-e2399.firebasestorage.app',
  );
}
