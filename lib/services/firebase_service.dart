import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api_service.dart';

class FirebaseService {
  static bool isInitialized = false;
  static String? fcmToken;

  /// Inisialisasi Firebase secara aman.
  /// Jika google-services.json / firebase_options.dart belum dipasang,
  /// aplikasi tetap berjalan normal memakai Laravel REST API.
  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      isInitialized = true;
      await _initMessaging();
    } catch (e) {
      isInitialized = false;
      debugPrint('Firebase belum dikonfigurasi (tambahkan google-services.json): $e');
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
      throw Exception(
        'Firebase belum dikonfigurasi. Tambahkan file google-services.json di android/app/ terlebih dahulu.',
      );
    }

    final googleSignIn = GoogleSignIn.instance;
    await googleSignIn.initialize();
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
