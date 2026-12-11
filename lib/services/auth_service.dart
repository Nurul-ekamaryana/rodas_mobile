import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Browser (Flutter Web): http://127.0.0.1:8000/api
  // Android Emulator: http://10.0.2.2:8000/api
  // Perangkat fisik: ganti dengan http://<IP_LAPTOP>:8000/api
  static String get baseUrl =>
      kIsWeb ? 'http://127.0.0.1:8000/api' : 'http://10.0.2.2:8000/api';

  // Isi dengan Web Client ID dari Google Cloud Console
static const String _webClientId =
    '350050253169-cdgnnpph5mgb5ncgnf9jpvl2brrh4esh.apps.googleusercontent.com';
    
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    clientId: kIsWeb ? _webClientId : null,
    serverClientId: kIsWeb ? null : _webClientId,
  );

  Future<dynamic> loginPetugas({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Accept': 'application/json'},
        body: {
          'username': identifier,
          'password': password,
          'portal': 'mobile',
        },
      );

      return _handleAuthResponse(response);
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal terhubung ke server: $e',
      };
    }
  }

  Future<dynamic> loginWithGoogle() async {
    try {
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();

      if (account == null) {
        return {
          'success': false,
          'message': 'Login Google dibatalkan',
        };
      }

      final auth = await account.authentication;

      if (auth.idToken == null && auth.accessToken == null) {
        return {
          'success': false,
          'message':
              'Token Google tidak tersedia. Periksa konfigurasi Client ID.',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/auth/google'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'id_token': auth.idToken,
          'access_token': auth.accessToken,
          'portal': 'mobile',
        }),
      );

      return _handleAuthResponse(response);
    } catch (e) {
      return {
        'success': false,
        'message': 'Login Google gagal: $e',
      };
    }
  }

Future<dynamic> _handleAuthResponse(http.Response response) async {
    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['status'] == true) {
      final user = data['user'];
      final String jabatan = (
        user['jabatan'] ??
        user['role']?['nama_jabatan'] ??
        data['role'] ??
        (user['id_jabatan']?.toString() == '2' ? 'petugas' : '')
      ).toString().toLowerCase();

      if (jabatan != 'petugas') {
        return {
          'success': false,
          'message': 'Aplikasi mobile ini khusus untuk Petugas.',
        };
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token'] ?? '');
      await prefs.setString('nama', user['nama'] ?? '');
      await prefs.setString('email', user['email'] ?? '');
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
      try {
        await http.post(
          Uri.parse('$baseUrl/logout'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
      } catch (_) {}
    }

    try {
      await _googleSignIn.signOut();
    } catch (_) {}

    await prefs.clear();
  }
}