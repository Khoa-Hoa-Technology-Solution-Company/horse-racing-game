import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _usersKey = 'users_db';
  static const String _currentUserKey = 'current_user';

  Future<Map<String, dynamic>?> login(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return null;

    try {
      final users = jsonDecode(usersJson) as Map<String, dynamic>;
      final userKey = _normalizeKey(username);
      if (!users.containsKey(userKey)) return null;

      final user = users[userKey] as Map<String, dynamic>;
      if (user['password'] != _hash(password)) return null;

      await prefs.setString(_currentUserKey, userKey);
      return {
        'username': user['username'],
        'displayName': user['displayName'] ?? user['username'],
        'balance': user['balance'] ?? 1000,
        'createdAt': user['createdAt'] ?? DateTime.now().toIso8601String(),
      };
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> register(
    String username,
    String password,
    String displayName,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);

    Map<String, dynamic> users = {};
    if (usersJson != null) {
      try {
        users = jsonDecode(usersJson) as Map<String, dynamic>;
      } catch (_) {}
    }

    final userKey = _normalizeKey(username);
    if (users.containsKey(userKey)) {
      return {'error': 'Tên đăng nhập đã tồn tại!'};
    }

    final newUser = {
      'username': username,
      'password': _hash(password),
      'displayName': displayName.isEmpty ? username : displayName,
      'balance': 1000,
      'raceCount': 1,
      'createdAt': DateTime.now().toIso8601String(),
    };

    users[userKey] = newUser;
    await prefs.setString(_usersKey, jsonEncode(users));
    await prefs.setString(_currentUserKey, userKey);

    return {
      'username': username,
      'displayName': displayName.isEmpty ? username : displayName,
      'balance': 1000,
      'createdAt': newUser['createdAt'],
    };
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  Future<Map<String, dynamic>?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userKey = prefs.getString(_currentUserKey);
    if (userKey == null) return null;

    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return null;

    try {
      final users = jsonDecode(usersJson) as Map<String, dynamic>;
      final user = users[userKey] as Map<String, dynamic>;
      return {
        'username': user['username'],
        'displayName': user['displayName'] ?? user['username'],
        'balance': user['balance'] ?? 1000,
        'raceCount': user['raceCount'] ?? 1,
        'createdAt': user['createdAt'],
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> updateBalance(String username, int newBalance) async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return;

    try {
      final users = jsonDecode(usersJson) as Map<String, dynamic>;
      final userKey = _normalizeKey(username);
      if (users.containsKey(userKey)) {
        (users[userKey] as Map<String, dynamic>)['balance'] = newBalance;
        await prefs.setString(_usersKey, jsonEncode(users));
      }
    } catch (_) {}
  }

  Future<void> updateRaceCount(String username, int raceCount) async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return;

    try {
      final users = jsonDecode(usersJson) as Map<String, dynamic>;
      final userKey = _normalizeKey(username);
      if (users.containsKey(userKey)) {
        (users[userKey] as Map<String, dynamic>)['raceCount'] = raceCount;
        await prefs.setString(_usersKey, jsonEncode(users));
      }
    } catch (_) {}
  }

  Future<void> resetBalance(String username) async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    if (usersJson == null) return;

    try {
      final users = jsonDecode(usersJson) as Map<String, dynamic>;
      final userKey = _normalizeKey(username);
      if (users.containsKey(userKey)) {
        (users[userKey] as Map<String, dynamic>)['balance'] = 1000;
        (users[userKey] as Map<String, dynamic>)['raceCount'] = 1;
        await prefs.setString(_usersKey, jsonEncode(users));
      }
    } catch (_) {}
  }

  String _normalizeKey(String s) => s.toLowerCase().trim();

  String _hash(String s) {
    int h = 0;
    for (int i = 0; i < s.length; i++) {
      h = (h * 31 + s.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return 'h$h';
  }
}
