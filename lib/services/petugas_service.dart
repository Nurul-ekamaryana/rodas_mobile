import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class PetugasService {
  Future<void> deleteReport(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final response = await http.delete(
      Uri.parse('${AuthService.baseUrl}/petugas/reports/$id'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || body is! Map || body['status'] != true) {
      final message = body is Map ? body['message'] : null;
      throw Exception(
        message ?? 'Gagal menghapus laporan (${response.statusCode})',
      );
    }
  }

  Future<List<dynamic>> fetchRoads() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/petugas/roads'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal memuat jaringan jalan (${response.statusCode})');
    }

    final body = jsonDecode(response.body);
    if (body is Map && body['type'] == 'FeatureCollection') {
      final features = body['features'];
      if (features is List) return features;
    }

    throw const FormatException('Format jaringan jalan tidak valid.');
  }

  Future<List<dynamic>> _fetchList(String endpoint) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}$endpoint'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal memuat $endpoint (${response.statusCode})');
    }

    final body = jsonDecode(response.body);
    if (body is List) return body;

    if (body is Map) {
      final data = body['data'];
      if (data is List) return data;
      if (data is Map && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
      if (body['assignments'] is List) {
        return body['assignments'] as List<dynamic>;
      }
      if (body['reports'] is List) {
        return body['reports'] as List<dynamic>;
      }
    }

    return [];
  }

  Future<dynamic> fetchDashboardData() async {
    final roadsFuture = fetchRoads();
    final results = await Future.wait([
      _fetchList('/petugas/assignments').catchError((_) => <dynamic>[]),
      _fetchList('/petugas/reports').catchError((_) => <dynamic>[]),
      _fetchList('/petugas/road-handlings').catchError((_) => <dynamic>[]),
      _fetchList('/petugas/surveys').catchError((_) => <dynamic>[]),
    ]);

    List<dynamic> roads = [];
    String? roadsError;
    try {
      roads = await roadsFuture;
    } catch (error) {
      roadsError = error.toString();
    }

    return {
      'assignments': results[0],
      'reports': results[1],
      'handlings': results[2],
      'surveys': results[3],
      'roads': roads,
      'roadsError': roadsError,
    };
  }
}
