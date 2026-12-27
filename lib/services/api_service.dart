import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Android Emulator gunakan 10.0.2.2; Windows/Web gunakan 127.0.0.1.
  // Jika pakai HP fisik, ganti dengan IP Wi-Fi laptop (misal http://192.168.1.10:8000/api).
  static String get baseUrl {
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  static const _tokenKey = 'ayokost_token';
  static const _userNameKey = 'ayokost_user_name';
  static const _userEmailKey = 'ayokost_user_email';
  static const _userPhoneKey = 'ayokost_user_phone';
  static const _userGenderKey = 'ayokost_user_gender';
  static const _userAddressKey = 'ayokost_user_address';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<String> getSavedUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey) ?? 'Hakim';
  }

  static Future<String> getSavedUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey) ?? 'hakim@ayokost.com';
  }

  static Future<Map<String, String>> getSavedUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'name': prefs.getString(_userNameKey) ?? 'Hakim',
      'email': prefs.getString(_userEmailKey) ?? 'hakim@ayokost.com',
      'phone': prefs.getString(_userPhoneKey) ?? '081234567890',
      'gender': prefs.getString(_userGenderKey) ?? 'Laki-laki',
      'address': prefs.getString(_userAddressKey) ?? 'Pekanbaru',
    };
  }

  static Future<void> saveSession(String token, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userNameKey, (user['name'] ?? 'Pemilik').toString());
    await prefs.setString(_userEmailKey, (user['email'] ?? '').toString());
    if (user['phone'] != null && user['phone'].toString().isNotEmpty) {
      await prefs.setString(_userPhoneKey, user['phone'].toString());
    }
    if (user['gender'] != null && user['gender'].toString().isNotEmpty) {
      await prefs.setString(_userGenderKey, user['gender'].toString());
    }
    if (user['address'] != null && user['address'].toString().isNotEmpty) {
      await prefs.setString(_userAddressKey, user['address'].toString());
    }
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userPhoneKey);
    await prefs.remove(_userGenderKey);
    await prefs.remove(_userAddressKey);
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _parseResponse(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    final message = body['message']?.toString() ?? 'Terjadi kesalahan (${response.statusCode})';
    throw Exception(message);
  }

  // ==================== AUTH ====================

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? firebaseUid,
    String? fcmToken,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/register'),
          headers: await _headers(),
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
            'firebase_uid': ?firebaseUid,
            'fcm_token': ?fcmToken,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final parsed = _parseResponse(res);
    final data = parsed['data'] as Map<String, dynamic>;
    await saveSession(data['token'].toString(), data['user'] as Map<String, dynamic>);
    return parsed;
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String? fcmToken,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: await _headers(),
          body: jsonEncode({
            'email': email,
            'password': password,
            'fcm_token': ?fcmToken,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final parsed = _parseResponse(res);
    final data = parsed['data'] as Map<String, dynamic>;
    await saveSession(data['token'].toString(), data['user'] as Map<String, dynamic>);
    return parsed;
  }

  static Future<Map<String, dynamic>> firebaseSync({
    required String firebaseUid,
    required String email,
    required String name,
    String? fcmToken,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/firebase-sync'),
          headers: await _headers(),
          body: jsonEncode({
            'firebase_uid': firebaseUid,
            'email': email,
            'name': name,
            'fcm_token': ?fcmToken,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final parsed = _parseResponse(res);
    final data = parsed['data'] as Map<String, dynamic>;
    await saveSession(data['token'].toString(), data['user'] as Map<String, dynamic>);
    return parsed;
  }

  static Future<void> updateFcmToken(String fcmToken) async {
    final token = await getToken();
    if (token == null || token.isEmpty) return;
    await http
        .post(
          Uri.parse('$baseUrl/auth/fcm-token'),
          headers: await _headers(),
          body: jsonEncode({'fcm_token': fcmToken}),
        )
        .timeout(const Duration(seconds: 10));
  }

  // ==================== DASHBOARD ====================

  static Future<Map<String, dynamic>> getDashboard() async {
    final res = await http
        .get(Uri.parse('$baseUrl/dashboard'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as Map<String, dynamic>;
  }

  // ==================== KOSTS ====================

  static Future<List<dynamic>> getKosts() async {
    final res = await http
        .get(Uri.parse('$baseUrl/kosts'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createKost(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/kosts'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<Map<String, dynamic>> updateKost(int id, Map<String, dynamic> payload) async {
    final res = await http
        .put(
          Uri.parse('$baseUrl/kosts/$id'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<void> deleteKost(int id) async {
    final res = await http
        .delete(Uri.parse('$baseUrl/kosts/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    _parseResponse(res);
  }

  // ==================== BOOKINGS / PENYEWA ====================

  static Future<List<dynamic>> getBookings() async {
    final res = await http
        .get(Uri.parse('$baseUrl/bookings'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createBooking(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/bookings'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<Map<String, dynamic>> updateBookingStatus(int id, String status) async {
    final res = await http
        .put(
          Uri.parse('$baseUrl/bookings/$id'),
          headers: await _headers(),
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  // ==================== PAYMENTS (MIDTRANS) ====================

  static Future<Map<String, dynamic>> getTransactions() async {
    final res = await http
        .get(Uri.parse('$baseUrl/transactions'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<Map<String, dynamic>> createPayment({
    required int bookingId,
    int? amount,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/payments/create'),
          headers: await _headers(),
          body: jsonEncode({
            'booking_id': bookingId,
            'amount': ?amount,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<Map<String, dynamic>> simulatePay(String orderId) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/payments/$orderId/simulate-pay'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  // ==================== SHIPPING / EKSPEDISI (RAJAONGKIR) ====================

  static Future<List<dynamic>> getShippingCities() async {
    final res = await http
        .get(Uri.parse('$baseUrl/shipping/cities'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<Map<String, dynamic>> calculateShippingCost({
    required String origin,
    required String destination,
    required int weight,
    required String courier,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/shipping/cost'),
          headers: await _headers(),
          body: jsonEncode({
            'origin': origin,
            'destination': destination,
            'weight': weight,
            'courier': courier,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<List<dynamic>> getShippingOrders() async {
    final res = await http
        .get(Uri.parse('$baseUrl/shipping/orders'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createShippingOrder(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/shipping/orders'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  // ==================== NOTIFICATIONS ====================

  static Future<List<dynamic>> getNotifications() async {
    final res = await http
        .get(Uri.parse('$baseUrl/notifications'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<void> markAllNotificationsRead() async {
    await http
        .post(Uri.parse('$baseUrl/notifications/read-all'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
  }

  // ==================== REVIEWS / ULASAN ====================

  static Future<Map<String, dynamic>> getReviews() async {
    final res = await http
        .get(Uri.parse('$baseUrl/reviews'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> replyReview(int reviewId, String ownerReply) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/reviews/$reviewId/reply'),
          headers: await _headers(),
          body: jsonEncode({'owner_reply': ownerReply}),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  // ==================== PROFILE & PASSWORD ====================

  static Future<Map<String, dynamic>> getProfile() async {
    final res = await http
        .get(Uri.parse('$baseUrl/auth/me'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    final user = parsed['data'] as Map<String, dynamic>;
    final token = await getToken() ?? '';
    if (token.isNotEmpty) await saveSession(token, user);
    return user;
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
    String? gender,
    String? address,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
    if (phone != null) await prefs.setString(_userPhoneKey, phone);
    if (gender != null) await prefs.setString(_userGenderKey, gender);
    if (address != null) await prefs.setString(_userAddressKey, address);

    final token = await getToken();
    if (token == null || token.isEmpty) {
      return {'status': true, 'message': 'Profil disimpan secara lokal'};
    }

    final res = await http
        .put(
          Uri.parse('$baseUrl/auth/profile'),
          headers: await _headers(),
          body: jsonEncode({
            'name': name,
            'phone': phone,
            'gender': gender,
            'address': address,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    final user = parsed['data'] as Map<String, dynamic>?;
    if (user != null) {
      await saveSession(token, user);
    }
    return parsed;
  }

  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/change-password'),
          headers: await _headers(),
          body: jsonEncode({
            'current_password': currentPassword,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/reset-password'),
          headers: await _headers(),
          body: jsonEncode({
            'email': email,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }

  // ==================== CHAT ====================

  static Future<List<dynamic>> getChats() async {
    final res = await http
        .get(Uri.parse('$baseUrl/chats'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<List<dynamic>> getChatMessages(String tenantName) async {
    final encoded = Uri.encodeComponent(tenantName);
    final res = await http
        .get(Uri.parse('$baseUrl/chats/$encoded'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final parsed = _parseResponse(res);
    return parsed['data'] as List<dynamic>;
  }

  static Future<Map<String, dynamic>> sendChatMessage({
    required String tenantName,
    String? message,
    int? voiceDuration,
    String senderRole = 'owner',
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/chats'),
          headers: await _headers(),
          body: jsonEncode({
            'tenant_name': tenantName,
            'sender_role': senderRole,
            'message': ?message,
            'voice_duration': ?voiceDuration,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return _parseResponse(res);
  }
}
