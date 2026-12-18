import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Konfigurasi Firebase untuk KebiasaanKu (project: kebiasaanku-a4784).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions belum dikonfigurasi untuk Web. '
        'Jalankan `flutterfire configure` jika ingin mengaktifkan Web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions hanya dikonfigurasi untuk Android.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBIZ94C95EzCJbnydwe_Gk3zrDlaPA_PiI',
    appId: '1:933355725957:android:090585be9bcac85f57f5ec',
    messagingSenderId: '933355725957',
    projectId: 'kebiasaanku-a4784',
    storageBucket: 'kebiasaanku-a4784.firebasestorage.app',
  );
}
