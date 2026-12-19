
import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../model/account_model.dart';
import '../view/login_screen.dart';
import 'home_controller.dart';
import 'bookings_list_controller.dart';
import 'admin_controller.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

class AuthController extends GetxController {
  static AuthController get instance {
    return Get.find<AuthController>();
  }

  final currentAccount = Rxn<Account>();
  final isAdmin = false.obs;
  final error = ''.obs;
  final isLoggingOut = false.obs;

  String? accessToken;
  String? refreshToken;

  Future<bool>? _refreshRequest;
  DateTime? _expiresAt;

  int sessionVersion = 0;

  bool get isVendor {
    return currentAccount.value?.role == AccountRole.vendor;
  }

  Map<String, String> get jsonHeaders {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
  }

  void _saveTokens(Map<String, dynamic> data) {
    final newAccessToken = data['accessToken'] as String;
    final newRefreshToken = data['refreshToken'] as String;
    final expiresIn = (data['expiresIn'] as num).toInt();

    accessToken = newAccessToken;
    refreshToken = newRefreshToken;

    _expiresAt = DateTime.now().add(
      Duration(seconds: expiresIn),
    );
  }

  Future<bool> authenticate(
    String email,
    String password,
  ) async {
    error.value = '';

    try {
      final response = await http.post(
        Uri.parse(ApiConstants.login),
        headers: jsonHeaders,
        body: jsonEncode({
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 15));

      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        error.value =
            result['error']?['message'] ?? 'Login failed.';

        return false;
      }

      final data = Map<String, dynamic>.from(result['data']);
      final account = Account.fromJson(data['account']);

      _saveTokens(data);

      sessionVersion++;
      _clearAccountState();

      currentAccount.value = account;
      isAdmin.value = account.role == AccountRole.vendor;

      return true;

    } on TimeoutException {
      error.value = 'Request timed out. Please try again.';

    } on http.ClientException {
      error.value = 'Check your backend and ngrok connection.';

    } on FormatException {
      error.value = 'Invalid server response.';

    } catch (e) {
      error.value = 'Unable to sign in. Please try again.';
    }

    return false;
  }

  Future<Account> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required AccountRole role,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.register),
        headers: jsonHeaders,
        body: jsonEncode({
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
          'role': role.name,
        }),
      ).timeout(const Duration(seconds: 15));

      final result = jsonDecode(response.body);

      if (response.statusCode != 201) {
        throw AuthException(
          result['error']?['message'] ?? 'Registration failed.',
        );
      }

      final data = result['data'];
      final account = Account.fromJson(data['account']);

      try {
        final logoutHeaders = jsonHeaders;

        logoutHeaders['Authorization'] =
            'Bearer ${data['accessToken']}';

        await http.post(
          Uri.parse(ApiConstants.logout),
          headers: logoutHeaders,
        ).timeout(const Duration(seconds: 15));

      } catch (_) {}

      return account;

    } on AuthException {
      rethrow;

    } on TimeoutException {
      throw const AuthException(
        'Request timed out. Check before registering again.',
      );

    } on http.ClientException {
      throw const AuthException(
        'Check your backend and ngrok connection.',
      );

    } catch (e) {
      throw const AuthException(
        'Unable to register. Please try again.',
      );
    }
  }

  Future<bool> refreshAccessToken() async {
    if (_refreshRequest != null) {
      return await _refreshRequest!;
    }

    final request = _performRefresh();

    _refreshRequest = request;

    try {
      final refreshed = await request;

      return refreshed;

    } finally {
      if (identical(_refreshRequest, request)) {
        _refreshRequest = null;
      }
    }
  }

  Future<bool> _performRefresh() async {
    final token = refreshToken;
    final version = sessionVersion;

    if (token == null || token.isEmpty) {
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse(ApiConstants.refresh),
        headers: jsonHeaders,
        body: jsonEncode({
          'refreshToken': token,
        }),
      ).timeout(const Duration(seconds: 15));

      if (version != sessionVersion) {
        return false;
      }

      if (response.statusCode != 200) {
        return false;
      }

      final result = jsonDecode(response.body);

      final data = Map<String, dynamic>.from(
        result['data'],
      );

      _saveTokens(data);

      return true;

    } catch (e) {
      return false;
    }
  }

  Future<String> getValidAccessToken() async {
    final version = sessionVersion;

    if (currentAccount.value == null || accessToken == null) {
      throw Exception('Please sign in again.');
    }

    if (_refreshRequest != null) {
      final refreshed = await _refreshRequest!;

      if (version != sessionVersion) {
        throw Exception('Your session has changed.');
      }

      if (!refreshed) {
        _endSession();

        throw Exception('Please sign in again.');
      }
    }

    final expiry = _expiresAt;

    final currentTime = DateTime.now().add(
      const Duration(seconds: 30),
    );

    if (expiry == null || currentTime.isAfter(expiry)) {
      final refreshed = await refreshAccessToken();

      if (version != sessionVersion) {
        throw Exception('Your session has changed.');
      }

      if (!refreshed) {
        _endSession();

        throw Exception(
          'Session expired. Please sign in again.',
        );
      }
    }

    return accessToken!;
  }

  Future<http.Response> authorizedRequest(
    Future<http.Response> Function(String token) request,
  ) async {
    final version = sessionVersion;

    final token = await getValidAccessToken();

    if (version != sessionVersion) {
      throw Exception('Your session has changed.');
    }

    var response = await request(token);

    if (version != sessionVersion) {
      throw Exception('Your session has changed.');
    }

    if (response.statusCode != 401) {
      return response;
    }

    bool refreshed;

    if (accessToken != token) {
      refreshed = true;
    } else {
      refreshed = await refreshAccessToken();
    }

    if (version != sessionVersion) {
      throw Exception('Your session has changed.');
    }

    if (!refreshed) {
      _endSession();

      throw Exception(
        'Session expired. Please sign in again.',
      );
    }

    response = await request(accessToken!);

    if (version != sessionVersion) {
      throw Exception('Your session has changed.');
    }

    if (response.statusCode == 401) {
      _endSession();

      throw Exception(
        'Session expired. Please sign in again.',
      );
    }

    return response;
  }
  Future<void> fetchProfile() async {
  final version = sessionVersion;

  final response = await authorizedRequest(
    (token) {
      final headers = jsonHeaders;
      headers['Authorization'] = 'Bearer $token';

      return http.get(
        Uri.parse(ApiConstants.profile),
        headers: headers,
      ).timeout(const Duration(seconds: 15));
    },
  );

  if (version != sessionVersion) {
    return;
  }

  if (response.statusCode != 200) {
    throw Exception('Unable to load profile.');
  }

  final result = jsonDecode(response.body);
  final account = Account.fromJson(result['data']);

  currentAccount.value = account;
  isAdmin.value = account.role == AccountRole.vendor;
}

Future<void> logout() async {
  if (isLoggingOut.value) {
    return;
  }

  isLoggingOut.value = true;

  final version = sessionVersion;
  bool serverLogout = false;

  try {
    if (currentAccount.value != null) {
      final response = await authorizedRequest(
        (token) {
          final headers = jsonHeaders;
          headers['Authorization'] = 'Bearer $token';

          return http.post(
            Uri.parse(ApiConstants.logout),
            headers: headers,
          ).timeout(const Duration(seconds: 15));
        },
      );

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        serverLogout = true;
      }
    }
  } catch (_) {
    // Local logout will still be performed.
  } finally {
    if (version == sessionVersion) {
      _endSession();

      if (!serverLogout) {
        Get.snackbar(
          'Signed out',
          'Local session cleared. Server logout could not be confirmed.',
        );
      }
    }

    isLoggingOut.value = false;
  }
}

void _endSession() {
  sessionVersion++;

  accessToken = null;
  refreshToken = null;
  _expiresAt = null;
  _refreshRequest = null;

  _clearAccountState();

  currentAccount.value = null;
  isAdmin.value = false;

  Get.offAll(() => const LoginScreen());
}

void _clearAccountState() {
  if (Get.isRegistered<HomeController>()) {
    final home = Get.find<HomeController>();

    home.favoritePhotos.clear();
    home.search.value = '';
    home.category.value = 'All';
  }

  if (Get.isRegistered<BookingsListController>()) {
    final bookings = Get.find<BookingsListController>();

    bookings.bookings.clear();
    bookings.selectedFilter.value = 'All';
  }

  if (Get.isRegistered<AdminController>()) {
    final admin = Get.find<AdminController>();

    admin.tab.value = 0;
    admin.requestFilter.value = 'Pending';
    admin.rentalFilter.value = 'All';
    admin.search.value = '';
  }
}

  // Keep your remaining existing functions here.
}
 