import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static late SharedPreferences prefs;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
  }

  static Future<void> setUser({
    required String token,
    required String email,
    required int userId,
    required String name,
    required bool online,
    required String workingMode,
    required String vehicleType,
    required DateTime sessionExpiresAt,
  }) async {
    await prefs.setString('token', token);
    await prefs.setString(
      'session_expires_at',
      sessionExpiresAt.toUtc().toIso8601String(),
    );
    await prefs.setString('email', email);
    await prefs.setString('name', name);
    await prefs.setString('workingMode', workingMode);
    await prefs.setString('vehicleType', vehicleType);
    await prefs.setInt('userId', userId);
    await prefs.setBool('online', online);
  }

  static Future<bool> setWorkingMode(String workingMode) async {
    return await prefs.setString('workingMode', workingMode);
  }

  static Future<bool> setVehicleType(String vehicleType) async {
    return await prefs.setString('vehicleType', vehicleType);
  }

  static Future<void> setPointAndOrders({
    required String points,
    required String orderCounter,
  }) async {
    await prefs.setString('points', points);
    await prefs.setString('orderCounter', orderCounter);
  }

  static String? getToken() => prefs.getString('token');
  static String? getEmail() => prefs.getString('email');
  static String? getName() => prefs.getString('name');
  static String? getPoints() => prefs.getString('points');
  static String? getWorkingMode() => prefs.getString('workingMode');
  static String? getVehicleType() => prefs.getString('vehicleType');
  static String? getOrderCounter() => prefs.getString('orderCounter');
  static int? getUserId() => prefs.getInt('userId');
  static bool? getOnline() => prefs.getBool('online');
  static Future<bool> setOnline(bool online) async => await prefs.setBool('online', online);

  static DateTime? getSessionExpiresAt() {
    final value = prefs.getString('session_expires_at');
    return value == null ? null : DateTime.tryParse(value);
  }

  static Future<void> updateSession({
    required String token,
    required DateTime sessionExpiresAt,
  }) async {
    await prefs.setString('token', token);
    await prefs.setString(
      'session_expires_at',
      sessionExpiresAt.toUtc().toIso8601String(),
    );
  }

  static Future<bool> setFaceVerified(
    bool verified, {
    DateTime? verifiedAt,
  }) async {
    final result = await prefs.setBool('face_verified', verified);
    if (verified) {
      await prefs.setString(
        'face_verified_at',
        (verifiedAt ?? DateTime.now()).toUtc().toIso8601String(),
      );
    } else {
      await prefs.remove('face_verified_at');
    }
    return result;
  }

  static bool isFaceVerified() {
    if (!(prefs.getBool('face_verified') ?? false)) return false;
    final value = prefs.getString('face_verified_at');
    final verifiedAt = value == null ? null : DateTime.tryParse(value);
    if (verifiedAt == null) return false;

    final verificationAge = DateTime.now().toUtc().difference(verifiedAt.toUtc());
    return !verificationAge.isNegative &&
        verificationAge < const Duration(hours: 24);
  }

  static bool hasValidSession() {
    final token = getToken();
    final userId = getUserId();
    final expiresAt = getSessionExpiresAt();
    return token != null &&
        token.isNotEmpty &&
        userId != null &&
        userId > 0 &&
        expiresAt != null &&
        expiresAt.isAfter(DateTime.now());
  }

  static bool isLoggedIn() {
    return hasValidSession() && isFaceVerified();
  }

  static Future<bool> setNotifications(bool enabled) async {
    return await prefs.setBool('notifications_enabled', enabled);
  }

  static bool getNotifications() =>
      prefs.getBool('notifications_enabled') ?? true;

  static Future<bool> setDarkMode(bool enabled) async {
    return await prefs.setBool('dark_mode_enabled', enabled);
  }

  static bool getDarkMode() =>
      prefs.getBool('dark_mode_enabled') ?? false;

  static void save(String key, List<String> value) {
    prefs.setStringList(key, value);
  }

  static List<String> get(String key) {
    return prefs.getStringList(key) ?? [];
  }

  /// Clears only user authentication/session data, preserving user preferences
  /// such as app language, dark mode, and notifications.
  static Future<void> clearSession() async {
    await prefs.remove('token');
    await prefs.remove('session_expires_at');
    await prefs.remove('email');
    await prefs.remove('name');
    await prefs.remove('workingMode');
    await prefs.remove('vehicleType');
    await prefs.remove('userId');
    await prefs.remove('online');
    await prefs.remove('points');
    await prefs.remove('orderCounter');
    await prefs.remove('face_verified');
    await prefs.remove('face_verified_at');
  }

  /// Backward-compatible clear that invokes clearSession.
  static Future<void> clear() async {
    await clearSession();
  }
}