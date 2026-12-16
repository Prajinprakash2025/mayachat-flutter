import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_models.dart';

class AuthService {
  static const _storageKey = 'mayachat_staff_user';
  SupabaseClient get _client => Supabase.instance.client;

  Future<StaffUser?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final user = StaffUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (user.id.isEmpty) return null;

      // Verify staff account is still active in Supabase
      final isActive = await _client.rpc('check_staff_active', params: {
        'p_user_id': user.id,
      });
      if (isActive == false) {
        await logout(user.id);
        return null;
      }
      await _upsertPresence(user, 'online');
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<StaffUser> login(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    final response = await _client.rpc('verify_staff_login', params: {
      'p_email': cleanEmail,
      'p_password': password,
    });

    dynamic account = response;
    if (response is List) {
      account = response.isNotEmpty ? response.first : null;
    }

    if (account == null || account is! Map<String, dynamic> || (account['id'] ?? '').toString().isEmpty) {
      throw Exception('Invalid email or password. Contact your workspace admin.');
    }

    final user = StaffUser.fromJson(account);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(user.toJson()));
    await _upsertPresence(user, 'online');
    return user;
  }

  Future<void> logout([String? userId]) async {
    final prefs = await SharedPreferences.getInstance();
    if (userId != null && userId.isNotEmpty) {
      try {
        await _client.from('user_presence').update({'status': 'offline'}).eq('user_id', userId);
      } catch (_) {}
    }
    await prefs.remove(_storageKey);
  }

  Future<void> _upsertPresence(StaffUser user, String status) async {
    try {
      await _client.from('user_presence').upsert({
        'user_id': user.id,
        'name': user.name,
        'avatar': user.avatar,
        'department': user.department,
        'role': user.role,
        'status': status,
        'status_text': '${user.role.toUpperCase()} • ${user.department.toUpperCase()}',
      });
    } catch (_) {}
  }
}
