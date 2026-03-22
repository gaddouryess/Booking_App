import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferenceHelper {
  static SharedPreferences? _prefs;

  Future<void> addToSearchHistory(String query) async {
    final history = await getSearchHistory();
    history.remove(query); // Retirer si déjà présent
    history.insert(0, query); // Ajouter au début

    // Limiter à 10 recherches
    if (history.length > 10) {
      history.removeLast();
    }

    final json = jsonEncode(history);
    await _prefs?.setString('search_history', json);
  }

  Future<void> addToTotalSpent(double amount) async {
    final current = await getTotalSpent();
    await _prefs?.setDouble('total_spent', current + amount);
  }

  Future<void> clearAll() async {
    await _prefs?.clear();
  }

  Future<void> clearSearchHistory() async {
    await _prefs?.remove('search_history');
  }

  // ========== CLEAR DATA ==========

  Future<void> clearUserData() async {
    await _prefs?.remove('user_name');
    await _prefs?.remove('user_email');
    await _prefs?.remove('user_id');
    await _prefs?.remove('user_role');
    await _prefs?.remove('user_profile_image');
    await _prefs?.remove('user_phone');
    await _prefs?.remove('user_address');
    await _prefs?.remove('session_token');
    await _prefs?.remove('refresh_token');
    await _prefs?.remove('last_login');
  }

  Future<int> getAppOpensCount() async {
    return _prefs?.getInt('app_opens') ?? 0;
  }

  Future<int> getBookingsCount() async {
    return _prefs?.getInt('total_bookings') ?? 0;
  }

  Future<String?> getCachedData(String key) async {
    return _prefs?.getString('cache_$key');
  }

  Future<DateTime?> getCacheTimestamp(String key) async {
    final str = _prefs?.getString('cache_${key}_timestamp');
    return str != null ? DateTime.parse(str) : null;
  }

  Future<String?> getCardExpiry() async {
    return _prefs?.getString('card_expiry');
  }

  Future<String?> getCardLastFour() async {
    return _prefs?.getString('card_last_four');
  }

  Future<String> getCurrency() async {
    return _prefs?.getString('app_currency') ?? 'EUR';
  }

  Future<bool> getDarkMode() async {
    return _prefs?.getBool('dark_mode') ?? false;
  }

  Future<int> getDefaultGuests() async {
    return _prefs?.getInt('default_guests') ?? 2;
  }

  Future<int> getDefaultNights() async {
    return _prefs?.getInt('default_nights') ?? 3;
  }

  Future<int> getDefaultRooms() async {
    return _prefs?.getInt('default_rooms') ?? 1;
  }

  Future<String> getLanguage() async {
    return _prefs?.getString('app_language') ?? 'fr';
  }

  Future<DateTime?> getLastLogin() async {
    final str = _prefs?.getString('last_login');
    return str != null ? DateTime.parse(str) : null;
  }

  Future<String?> getLastSearch() async {
    return _prefs?.getString('last_search');
  }

  Future<bool> getNotificationEnabled() async {
    return _prefs?.getBool('notifications_enabled') ?? true;
  }

  Future<bool> getOnboardingCompleted() async {
    return _prefs?.getBool('onboarding_completed') ?? false;
  }

  Future<String?> getPaymentMethod() async {
    return _prefs?.getString('payment_method');
  }

  Future<String?> getRefreshToken() async {
    return _prefs?.getString('refresh_token');
  }

  Future<Map<String, dynamic>?> getSearchFilters() async {
    final json = _prefs?.getString('search_filters');
    return json != null ? jsonDecode(json) : null;
  }

  Future<List<String>> getSearchHistory() async {
    final json = _prefs?.getString('search_history');
    if (json != null) {
      final list = jsonDecode(json) as List;
      return list.cast<String>();
    }
    return [];
  }

  Future<String?> getSessionToken() async {
    return _prefs?.getString('session_token');
  }

  Future<double> getTotalSpent() async {
    return _prefs?.getDouble('total_spent') ?? 0.0;
  }

  Future<String?> getUserAddress() async {
    return _prefs?.getString('user_address');
  }

  Future<Map<String, dynamic>> getUserData() async {
    return {
      'name': await getUserName(),
      'email': await getUserEmail(),
      'userId': await getUserId(),
      'role': await getUserRole(),
      'profileImage': await getUserProfileImage(),
      'phone': await getUserPhone(),
      'address': await getUserAddress(),
    };
  }

  Future<String?> getUserEmail() async {
    return _prefs?.getString('user_email');
  }

  Future<String?> getUserId() async {
    return _prefs?.getString('user_id');
  }

  Future<String?> getUserName() async {
    return _prefs?.getString('user_name');
  }

  Future<String?> getUserPhone() async {
    return _prefs?.getString('user_phone');
  }

  Future<String?> getUserProfileImage() async {
    return _prefs?.getString('user_profile_image');
  }

  Future<String?> getUserRole() async {
    return _prefs?.getString('user_role');
  }

  // ========== STATISTICS ==========

  Future<void> incrementAppOpens() async {
    final current = await getAppOpensCount();
    await _prefs?.setInt('app_opens', current + 1);
  }

  Future<void> incrementBookingsCount() async {
    final current = await getBookingsCount();
    await _prefs?.setInt('total_bookings', current + 1);
  }

  Future<bool> isCacheValid(String key, Duration validity) async {
    final timestamp = await getCacheTimestamp(key);
    if (timestamp == null) return false;

    final now = DateTime.now();
    return now.difference(timestamp) < validity;
  }

  Future<bool> isLoggedIn() async {
    final userId = await getUserId();
    final sessionToken = await getSessionToken();
    return userId != null && sessionToken != null;
  }

  Future<void> logout() async {
    await clearUserData();
  }

  // ========== CACHE ==========

  Future<void> saveCachedData(String key, String data) async {
    await _prefs?.setString('cache_$key', data);
  }

  Future<void> saveCacheTimestamp(String key, DateTime timestamp) async {
    await _prefs?.setString(
      'cache_${key}_timestamp',
      timestamp.toIso8601String(),
    );
  }

  Future<void> saveCardExpiry(String expiry) async {
    await _prefs?.setString('card_expiry', expiry);
  }

  Future<void> saveCardLastFour(String lastFour) async {
    await _prefs?.setString('card_last_four', lastFour);
  }

  // ========== BOOKING PREFERENCES ==========

  Future<void> saveDefaultGuests(int guests) async {
    await _prefs?.setInt('default_guests', guests);
  }

  Future<void> saveDefaultNights(int nights) async {
    await _prefs?.setInt('default_nights', nights);
  }

  Future<void> saveDefaultRooms(int rooms) async {
    await _prefs?.setInt('default_rooms', rooms);
  }

  Future<void> saveLastLogin(DateTime date) async {
    await _prefs?.setString('last_login', date.toIso8601String());
  }

  // ========== SEARCH PREFERENCES ==========

  Future<void> saveLastSearch(String search) async {
    await _prefs?.setString('last_search', search);
  }

  // ========== PAYMENT PREFERENCES ==========

  Future<void> savePaymentMethod(String method) async {
    await _prefs?.setString('payment_method', method);
  }

  Future<void> saveRefreshToken(String token) async {
    await _prefs?.setString('refresh_token', token);
  }

  Future<void> saveSearchFilters(Map<String, dynamic> filters) async {
    final json = jsonEncode(filters);
    await _prefs?.setString('search_filters', json);
  }

  // ========== SESSION DATA ==========

  Future<void> saveSessionToken(String token) async {
    await _prefs?.setString('session_token', token);
  }

  Future<void> saveUserAddress(String address) async {
    await _prefs?.setString('user_address', address);
  }

  // ========== HELPER METHODS ==========

  Future<void> saveUserData({
    required String name,
    required String email,
    required String userId,
    required String role,
    String? profileImage,
    String? phone,
    String? address,
  }) async {
    await saveUserName(name);
    await saveUserEmail(email);
    await saveUserId(userId);
    await saveUserRole(role);

    if (profileImage != null) {
      await saveUserProfileImage(profileImage);
    }

    if (phone != null) {
      await saveUserPhone(phone);
    }

    if (address != null) {
      await saveUserAddress(address);
    }
  }

  Future<void> saveUserEmail(String email) async {
    await _prefs?.setString('user_email', email);
  }

  Future<void> saveUserId(String id) async {
    await _prefs?.setString('user_id', id);
  }

  // ========== USER DATA ==========

  Future<void> saveUserName(String name) async {
    await _prefs?.setString('user_name', name);
  }

  Future<void> saveUserPhone(String phone) async {
    await _prefs?.setString('user_phone', phone);
  }

  Future<void> saveUserProfileImage(String imageUrl) async {
    await _prefs?.setString('user_profile_image', imageUrl);
  }

  Future<void> saveUserRole(String role) async {
    await _prefs?.setString('user_role', role);
  }

  Future<void> setCurrency(String currency) async {
    await _prefs?.setString('app_currency', currency);
  }

  Future<void> setDarkMode(bool darkMode) async {
    await _prefs?.setBool('dark_mode', darkMode);
  }

  Future<void> setLanguage(String language) async {
    await _prefs?.setString('app_language', language);
  }

  Future<void> setNotificationEnabled(bool enabled) async {
    await _prefs?.setBool('notifications_enabled', enabled);
  }

  // ========== APP SETTINGS ==========

  Future<void> setOnboardingCompleted(bool completed) async {
    await _prefs?.setBool('onboarding_completed', completed);
  }

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }
}
