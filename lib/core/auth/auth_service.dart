import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/user_repository.dart';
import 'jwt_helper.dart';

// ---------------------------------------------------------------------------
// User roles
// ---------------------------------------------------------------------------
enum UserRole { kitchenStaff, admin, user }

// ---------------------------------------------------------------------------
// User model
// ---------------------------------------------------------------------------
class CaferioUser {
  final String email;
  final UserRole role;
  final String name;
  final List<String> favorites;
  final int orderCount;
  final double valueHistory;

  const CaferioUser({
    required this.email,
    required this.role,
    required this.name,
    this.favorites = const [],
    this.orderCount = 0,
    this.valueHistory = 0.0,
  });

  /// The landing route for this role after successful login.
  String get homeRoute {
    switch (role) {
      case UserRole.kitchenStaff:
        return '/kitchen';
      case UserRole.admin:
        return '/manager';
      case UserRole.user:
        return '/home';
    }
  }

  String get displayRole {
    switch (role) {
      case UserRole.kitchenStaff:
        return 'Kitchen Staff';
      case UserRole.admin:
        return 'Admin';
      case UserRole.user:
        return 'User';
    }
  }
}

// ---------------------------------------------------------------------------
// AuthService — credential "database" + session management
// ---------------------------------------------------------------------------
class AuthService extends ChangeNotifier {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  // ── Credential database ─────────────────────────────────────────────────
  // Stored as { email: (hashedPassword, role) } — passwords are hashed with
  // a simple deterministic hash for in-memory safety (no plaintext storage).
  static final Map<String, _Credential> _db = {
    'caferiochef@gmail.com': _Credential(
      passwordHash: _hash('caferiochef'),
      role: UserRole.kitchenStaff,
    ),
    'caferioadmin@gmail.com': _Credential(
      passwordHash: _hash('caferioadmin'),
      role: UserRole.admin,
    ),
  };

  // ── Session state ────────────────────────────────────────────────────────
  CaferioUser? _currentUser;
  CaferioUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  // ── SharedPreferences keys ───────────────────────────────────────────────
  static const _kToken = 'caferio_jwt_token';
  static const _kEmail = 'caferio_logged_email'; // kept for legacy cleanup

  // ── Init — restore session from persistent storage ───────────────────────
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Clean up legacy email session if it exists
    if (prefs.containsKey(_kEmail)) {
      await prefs.remove(_kEmail);
    }

    final token = prefs.getString(_kToken);
    if (token != null) {
      final payload = JwtHelper.verifyAndDecode(token);
      if (payload != null) {
        final email = payload['email'] as String;
        final roleStr = payload['role'] as String;
        final name = payload['name'] as String;

        UserRole role;
        if (roleStr == 'kitchenStaff') {
          role = UserRole.kitchenStaff;
        } else if (roleStr == 'admin') {
          role = UserRole.admin;
        } else {
          role = UserRole.user;
        }

        if (role == UserRole.user) {
          try {
            final userJsonStr = await UserRepository.instance.getUser(email);
            if (userJsonStr != null) {
              final data = jsonDecode(userJsonStr);
              _currentUser = CaferioUser(
                email: email,
                role: role,
                name: name,
                favorites: List<String>.from(data['favorites'] ?? []),
                orderCount: data['orderCount'] ?? 0,
                valueHistory: (data['valueHistory'] ?? 0.0).toDouble(),
              );
            } else {
              _currentUser = CaferioUser(email: email, role: role, name: name);
            }
          } catch (_) {
            _currentUser = CaferioUser(email: email, role: role, name: name);
          }
        } else {
          _currentUser = CaferioUser(email: email, role: role, name: name);
        }
      } else {
        // Token was invalid or expired, clean it up
        await prefs.remove(_kToken);
      }
      notifyListeners();
    }
  }

  // ── Login ────────────────────────────────────────────────────────────────
  /// Returns null on success, or an error message string on failure.
  Future<String?> login(String email, String password) async {
    final trimmedEmail = email.trim().toLowerCase();

    // Check if it's one of the hardcoded chef/admin credentials
    final cred = _db[trimmedEmail];
    if (cred != null) {
      if (cred.passwordHash != _hash(password)) {
        return 'Incorrect password. Please try again.';
      }
      
      final roleStr = cred.role == UserRole.kitchenStaff ? 'kitchenStaff' : 'admin';
      final name = cred.role == UserRole.kitchenStaff ? 'Chef' : 'Admin';
      
      final token = JwtHelper.createToken(
        email: trimmedEmail,
        role: roleStr,
        name: name,
      );

      _currentUser = CaferioUser(
        email: trimmedEmail,
        role: cred.role,
        name: name,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kToken, token);
      notifyListeners();
      return null; // success
    }

    // Check Hive for user accounts
    final userJsonStr = await UserRepository.instance.getUser(trimmedEmail);
    if (userJsonStr == null) {
      return 'No account found for that email.';
    }

    try {
      final data = jsonDecode(userJsonStr);
      if (data['passwordHash'] != _hash(password)) {
        return 'Incorrect password. Please try again.';
      }

      final name = data['name'] ?? 'User';
      final token = JwtHelper.createToken(
        email: trimmedEmail,
        role: 'user',
        name: name,
      );

      _currentUser = CaferioUser(
        email: trimmedEmail,
        role: UserRole.user,
        name: name,
        favorites: List<String>.from(data['favorites'] ?? []),
        orderCount: data['orderCount'] ?? 0,
        valueHistory: (data['valueHistory'] ?? 0.0).toDouble(),
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kToken, token);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Failed to log in. Invalid account data.';
    }
  }

  // ── Sign Up ──────────────────────────────────────────────────────────────
  /// Returns null on success, or an error message string on failure.
  Future<String?> signUp(String name, String email, String password) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (_db.containsKey(trimmedEmail)) {
      return 'An account already exists with this email.';
    }

    final exists = await UserRepository.instance.userExists(trimmedEmail);
    if (exists) {
      return 'An account already exists with this email.';
    }

    final userMap = {
      'name': name.trim(),
      'email': trimmedEmail,
      'passwordHash': _hash(password),
      'role': 'user',
      'favorites': [],
      'orderCount': 0,
      'valueHistory': 0.0,
    };

    await UserRepository.instance.saveUser(trimmedEmail, jsonEncode(userMap));

    final token = JwtHelper.createToken(
      email: trimmedEmail,
      role: 'user',
      name: name.trim(),
    );

    // Auto-login
    _currentUser = CaferioUser(
      email: trimmedEmail,
      role: UserRole.user,
      name: name.trim(),
      favorites: const [],
      orderCount: 0,
      valueHistory: 0.0,
    );
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    notifyListeners();
    return null;
  }

  // ── Toggle Favorite ──────────────────────────────────────────────────────
  Future<void> toggleFavorite(String dishName) async {
    final user = _currentUser;
    if (user == null || user.role != UserRole.user) return;

    final newFavorites = List<String>.from(user.favorites);
    if (newFavorites.contains(dishName)) {
      newFavorites.remove(dishName);
    } else {
      newFavorites.add(dishName);
    }

    _currentUser = CaferioUser(
      email: user.email,
      role: user.role,
      name: user.name,
      favorites: newFavorites,
      orderCount: user.orderCount,
      valueHistory: user.valueHistory,
    );

    await saveCurrentUser();
    notifyListeners();
  }

  // ── Save Current User ───────────────────────────────────────────────────
  Future<void> saveCurrentUser() async {
    final user = _currentUser;
    if (user == null || user.role != UserRole.user) return;

    final userJsonStr = await UserRepository.instance.getUser(user.email);
    if (userJsonStr != null) {
      try {
        final data = Map<String, dynamic>.from(jsonDecode(userJsonStr));
        data['favorites'] = user.favorites;
        data['orderCount'] = user.orderCount;
        data['valueHistory'] = user.valueHistory;
        await UserRepository.instance.saveUser(user.email, jsonEncode(data));
      } catch (_) {}
    }
  }

  // ── Logout ───────────────────────────────────────────────────────────────
  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    notifyListeners();
  }

  // ── Simple deterministic hash (no plaintext storage) ────────────────────
  static int _hash(String value) {
    // djb2-inspired hash for Dart
    var hash = 5381;
    for (final codeUnit in value.codeUnits) {
      hash = ((hash << 5) + hash) ^ codeUnit;
      hash &= 0x7FFFFFFF; // keep positive 31-bit integer
    }
    return hash;
  }
}

// ---------------------------------------------------------------------------
// Internal credential record
// ---------------------------------------------------------------------------
class _Credential {
  final int passwordHash;
  final UserRole role;

  const _Credential({required this.passwordHash, required this.role});
}

