import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Change this to your server URL before running
const String kBaseUrl = 'http://10.0.2.2:8000'; // Android emulator → localhost
// For physical device, use your machine's local IP: 'http://192.168.x.x:8000'
// For production: 'https://your-domain.com'

const _storage = FlutterSecureStorage();
const _tokenKey = 'm4m_token';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  // ── Token management ────────────────────────────────────────────────────

  static Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  static Future<String?> getToken() =>
      _storage.read(key: _tokenKey);

  static Future<void> clearToken() =>
      _storage.delete(key: _tokenKey);

  static Future<bool> isLoggedIn() async =>
      (await getToken()) != null;

  // ── Shared headers ──────────────────────────────────────────────────────

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    if (token == null) throw ApiException(401, 'Not logged in');
    return {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };
  }

  static void _checkResponse(http.Response r) {
    if (r.statusCode == 401) {
      clearToken();
      throw ApiException(401, 'Session expired. Please log in again.');
    }
    if (r.statusCode == 402) {
      final body = jsonDecode(r.body);
      throw ApiException(402, body['detail']?['message'] ?? 'Insufficient credits');
    }
    if (r.statusCode >= 400) {
      String msg = 'Something went wrong (${r.statusCode})';
      try {
        final body = jsonDecode(r.body);
        msg = body['detail'] ?? msg;
      } catch (_) {}
      throw ApiException(r.statusCode, msg);
    }
  }

  // ── Auth ────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> login(
      String username, String password) async {
    final r = await http.post(
      Uri.parse('$kBaseUrl/api/v1/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    _checkResponse(r);
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    await saveToken(data['token'] as String);
    return data;
  }

  static Future<void> logout() => clearToken();

  // ── Credits ─────────────────────────────────────────────────────────────

  static Future<int> getCredits() async {
    final r = await http.get(
      Uri.parse('$kBaseUrl/api/v1/credits'),
      headers: await _authHeaders(),
    );
    _checkResponse(r);
    return (jsonDecode(r.body)['credits'] as num).toInt();
  }

  // ── Generate ────────────────────────────────────────────────────────────

  static Future<String> generate({
    required File image,
    required String ageRange,
    required String gender,
    required String bodyFocus,
    required String background,
  }) async {
    final headers = await _authHeaders();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$kBaseUrl/api/v1/generate'),
    )
      ..headers.addAll(headers)
      ..fields['age_range']  = ageRange
      ..fields['gender']     = gender
      ..fields['body_focus'] = bodyFocus
      ..fields['background'] = background
      ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final streamed = await request.send();
    final r        = await http.Response.fromStream(streamed);
    _checkResponse(r);
    return jsonDecode(r.body)['job_id'] as String;
  }

  // ── Status polling ──────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getStatus(String jobId) async {
    final r = await http.get(
      Uri.parse('$kBaseUrl/api/v1/status/$jobId'),
      headers: await _authHeaders(),
    );
    _checkResponse(r);
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  // ── Results ─────────────────────────────────────────────────────────────

  static Future<List<String>> getResults(String jobId) async {
    final r = await http.get(
      Uri.parse('$kBaseUrl/api/v1/results/$jobId'),
      headers: await _authHeaders(),
    );
    _checkResponse(r);
    final images = jsonDecode(r.body)['images'] as List;
    return images
        .map((img) => '$kBaseUrl${img['url']}')
        .toList();
  }

  // ── Poll until done ─────────────────────────────────────────────────────

  static Stream<double> pollProgress(String jobId) async* {
    while (true) {
      await Future.delayed(const Duration(seconds: 2));
      final status = await getStatus(jobId);
      final total     = (status['total']     as num).toInt();
      final completed = (status['completed'] as num).toInt();
      final done      = status['done'] as bool;

      yield total > 0 ? completed / total : 0.0;
      if (done) break;
    }
  }
}
