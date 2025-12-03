import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const String baseUrl = "https://subordinative-connately-elianna.ngrok-free.dev";
const String tokenKey = "auth_token";
const String userIdKey = "user_id";

class AuthService {
  static final AuthService _instance = AuthService._internal();
  final Dio _dio = Dio();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  String? _token;
  String? _userId;

  AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  // Initialize by loading token and userId from secure storage
  Future<void> init() async {
    _token = await _secureStorage.read(key: tokenKey);
    _userId = await _secureStorage.read(key: userIdKey);
  }

  // Get current token
  String? get token => _token;

  // Get current user ID
  String? get userId => _userId;

  // Check if user is logged in
  bool get isLoggedIn => _token != null;

  // Sign up
  Future<bool> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    try {
      final response = await _dio.post(
        "$baseUrl/api/auth/register",
        data: {
          "email": email,
          "password": password,
          "firstName": firstName,
          "lastName": lastName,
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final token = response.data["token"];
        final userId = response.data["user"]?["id"];
        if (token != null && userId != null) {
          await _saveToken(token, userId);
          return true;
        }
      }
      return false;
    } catch (e) {
      print("SignUp Error: $e");
      return false;
    }
  }

  // Sign in
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        "$baseUrl/api/auth/signin",
        data: {
          "email": email,
          "password": password,
        },
      );

      if (response.statusCode == 200) {
        final token = response.data["token"];
        final userId = response.data["user"]?["id"];
        if (token != null && userId != null) {
          await _saveToken(token, userId);
          return true;
        }
      }
      return false;
    } catch (e) {
      print("SignIn Error: $e");
      return false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    _token = null;
    _userId = null;
    await _secureStorage.delete(key: tokenKey);
    await _secureStorage.delete(key: userIdKey);
  }

  // Get current user data
  Future<Map<String, dynamic>?> getCurrentUser() async {
    try {
      final headers = getAuthHeaders();
      final response = await _dio.get(
        "$baseUrl/api/user/me",
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        print("✅ [AuthService] User data fetched: ${response.data}");
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print("❌ [AuthService] Get Current User Error: $e");
      return null;
    }
  }

  // Update user data
  Future<bool> updateUserData({
    required String firstName,
    required String lastName,
    required String email,
  }) async {
    try {
      final headers = getAuthHeaders();
      final response = await _dio.put(
        "$baseUrl/api/user/me",
        data: {
          "firstName": firstName,
          "lastName": lastName,
          "email": email,
        },
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        print("✅ [AuthService] User data updated successfully");
        return true;
      }
      return false;
    } catch (e) {
      print("❌ [AuthService] Update User Data Error: $e");
      return false;
    }
  }

  // Change password
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final headers = getAuthHeaders();
      final response = await _dio.put(
        "$baseUrl/api/users/me/password",
        data: {
          "currentPassword": currentPassword,
          "newPassword": newPassword,
        },
        options: Options(headers: headers),
      );

      if (response.statusCode == 200) {
        print("✅ [AuthService] Password changed successfully");
        return true;
      }
      return false;
    } catch (e) {
      print("❌ [AuthService] Change Password Error: $e");
      return false;
    }
  }

  // Save token and userId to secure storage
  Future<void> _saveToken(String token, String userId) async {
    _token = token;
    _userId = userId;
    await _secureStorage.write(key: tokenKey, value: token);
    await _secureStorage.write(key: userIdKey, value: userId);
  }

  // Get authorization headers
  Map<String, String> getAuthHeaders() {
    if (_token == null) return {};
    return {
      "Authorization": "Bearer $_token",
    };
  }
}
