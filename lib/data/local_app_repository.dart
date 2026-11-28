import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract interface class AppDataRepository {
  Future<Map<String, dynamic>?> load();
  Future<void> save(Map<String, dynamic> data);
}

class SharedPreferencesAppDataRepository implements AppDataRepository {
  static const _storageKey = 'absence_app.data.v1';

  @override
  Future<Map<String, dynamic>?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_storageKey);
    if (encoded == null) return null;
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Stored application data must be an object.');
    }
    return decoded;
  }

  @override
  Future<void> save(Map<String, dynamic> data) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_storageKey, jsonEncode(data));
    if (!saved) {
      throw StateError('Could not save application data locally.');
    }
  }
}
