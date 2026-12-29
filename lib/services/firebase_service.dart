import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api_service.dart';

class FirebaseService {
  static bool isInitialized = false;
  static String? fcmToken;
  static String? lastInitError;

  static const _webClientId =
      '549683636235-inghi24mhs2ghkub39fs326l77jut88m.apps.googleusercontent.com';

  static const _androidOptions = FirebaseOptions(
    apiKey: 'AIzaSyBMUfX04_Af-gvT23dXmUHKNcUY6BwOGIg',
    appId: '1:549683636235:android:0f8d936734f1daec8e3f0e',
    messagingSenderId: '549683636235',
    projectId: 'ayokost-app',
    storageBucket: 'ayokost-app.firebasestorage.app',
  );

  /// Inisialisasi Firebase secara aman.
  static Future<void> init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _androidOptions);
      }
      isInitialized = true;
      lastInitError = null;
      await _initMessaging();
      await _autoSyncCurrentUser();
    } catch (e) {
      isInitialized = false;
      lastInitError = e.toString();
      debugPrint('Firebase init error: $e');
    }
  }

  /// Jika user sudah pernah login di Firebase Auth, otomatis sinkronkan ulang
  /// UID + FCM token ke backend Laravel saat aplikasi dibuka/di-restart.
  static Future<void> _autoSyncCurrentUser() async {
    if (!isInitialized) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && (user.email?.isNotEmpty ?? false)) {
        await ApiService.firebaseSync(
          firebaseUid: user.uid,
          email: user.email!,
          name: (user.displayName != null && user.displayName!.trim().isNotEmpty)
              ? user.displayName!.trim()
              : user.email!.split('@').first,
          fcmToken: fcmToken,
        );
      }
    } catch (e) {
      debugPrint('Auto sync Firebase ke Laravel dilewati: $e');
    }
  }

  static Future<void> _initMessaging() async {
    if (!isInitialized) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      // ignore: deprecated_member_use
      fcmToken = await messaging.getToken();
      debugPrint('FCM Token: $fcmToken');

      if (fcmToken != null) {
        await ApiService.updateFcmToken(fcmToken!);
      }

      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        fcmToken = newToken;
        ApiService.updateFcmToken(newToken);
      });
    } catch (e) {
      debugPrint('FCM init error: $e');
    }
  }

  /// Registrasi dengan Email (Firebase Auth + sinkron ke Laravel MySQL)
  static Future<void> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    String? uid;
    if (isInitialized) {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);
      uid = credential.user?.uid;
    }

    await ApiService.register(
      name: name,
      email: email,
      password: password,
      firebaseUid: uid,
      fcmToken: fcmToken,
    );
  }

  /// Login dengan Email (Firebase Auth jika aktif + sinkron ke Laravel MySQL)
  static Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    if (isInitialized) {
      try {
        final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = credential.user;
        if (user != null) {
          await ApiService.firebaseSync(
            firebaseUid: user.uid,
            email: user.email ?? email,
            name: user.displayName ?? email.split('@').first,
            fcmToken: fcmToken,
          );
          return;
        }
      } catch (e) {
        debugPrint('Firebase login fallback to Laravel API: $e');
      }
    }

    await ApiService.login(
      email: email,
      password: password,
      fcmToken: fcmToken,
    );
  }

  /// Login / Registrasi dengan Google (Firebase Auth + sinkron ke Laravel MySQL)
  static Future<void> signInWithGoogle() async {
    if (!isInitialized) {
      await init();
    }
    if (!isInitialized) {
      throw Exception(
        'Firebase belum siap: ${lastInitError ?? "silakan jalankan ulang flutter run"}',
      );
    }

    final googleSignIn = GoogleSignIn.instance;
    await googleSignIn.initialize(serverClientId: _webClientId);
    final googleAccount = await googleSignIn.authenticate();
    final idToken = googleAccount.authentication.idToken;

    if (idToken == null) {
      throw Exception('Gagal mendapatkan Google ID Token.');
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
    final user = userCredential.user;

    if (user == null) {
      throw Exception('Login Google dibatalkan.');
    }

    await ApiService.firebaseSync(
      firebaseUid: user.uid,
      email: user.email ?? googleAccount.email,
      name: user.displayName ?? googleAccount.displayName ?? 'Pemilik Kos',
      fcmToken: fcmToken,
    );
  }

  static Future<void> signOut() async {
    if (isInitialized) {
      await FirebaseAuth.instance.signOut();
    }
    await ApiService.clearSession();
  }
}
