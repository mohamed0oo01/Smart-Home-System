import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/control_state_model.dart';
import '../models/sensor_model.dart';

class ApiService {
  static const String _ipKey = 'ip';
  static const Duration _requestTimeout = Duration(seconds: 4);

  static Future<void> saveIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ipKey, ip);
  }

  static Future<String?> getSavedIp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_ipKey);
  }

  static Future<void> clearIp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ipKey);
  }

  static Future<String?> getBaseUrl() async {
    final ip = await getSavedIp();
    if (ip == null || ip.isEmpty) {
      return null;
    }

    return 'http://$ip';
  }

  static Future<SensorModel?> getData() async {
    final baseUrl = await getBaseUrl();
    if (baseUrl == null) {
      return null;
    }

    final json = await _getJson(Uri.parse('$baseUrl/data'));
    if (json == null) {
      return null;
    }

    return SensorModel.fromJson(json);
  }

  static Future<ControlStateModel?> getControl() async {
    final baseUrl = await getBaseUrl();
    if (baseUrl == null) {
      return null;
    }

    final json = await _getJson(Uri.parse('$baseUrl/control'));
    if (json == null) {
      return null;
    }

    return ControlStateModel.fromJson(json);
  }

  static Future<bool> sendControl({
    String? mode,
    int? led,
    int? fan,
    int? buzzer,
  }) async {
    final baseUrl = await getBaseUrl();
    if (baseUrl == null) {
      return false;
    }

    final params = <String, String>{};
    if (mode != null && mode.isNotEmpty) {
      params['mode'] = mode;
    }
    if (led != null) {
      params['led'] = '$led';
    }
    if (fan != null) {
      params['fan'] = '$fan';
    }
    if (buzzer != null) {
      params['buzzer'] = '$buzzer';
    }

    if (params.isEmpty) {
      return true;
    }

    final uri = Uri.parse('$baseUrl/control').replace(queryParameters: params);

    try {
      final response = await http.get(uri).timeout(_requestTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    try {
      final response = await http.get(uri).timeout(_requestTimeout);
      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return null;
    }

    return null;
  }
}
