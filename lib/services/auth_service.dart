import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Gunakan http://10.0.2.2:8000/api di Android Emulator
  // atau http://<IP_LAPTOP>:8000/api di perangkat fisik
  static const String baseUrl = 'http://10.0.2.2:8000/api';

  Future<Map<String, dynamic>> loginPetugas({
    required String username,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Accept': 'application/json'},
      body: {
        'username': username,
        'password': password,
        'portal': 'mobile',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['status'] == true) {
      final user = data['user'];
      final String jabatan = (user['jabatan'] ?? '').toString().toLowerCase();

      if (jabatan != 'petugas') {
        return {
          'success': false,
          'message': 'Aplikasi mobile ini khusus untuk Petugas.',
        };
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('nama', user['nama'] ?? '');
      await prefs.setString('username', user['username'] ?? '');
      await prefs.setString('notlp', user['notlp'] ?? '');
      await prefs.setString('alamat', user['alamat'] ?? '');
      await prefs.setString('jabatan', jabatan);

      return {'success': true, 'user': user};
    }

    return {
      'success': false,
      'message': data['message'] ?? 'Login gagal',
    };
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token != null) {
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    }
    await prefs.clear();
  }
}