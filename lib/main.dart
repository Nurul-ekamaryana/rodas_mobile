import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pages/login_petugas_page.dart';
import 'pages/petugas_dashboard_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');
  final jabatan = prefs.getString('jabatan');

  final startPage = (token != null && jabatan == 'petugas')
      ? const PetugasDashboardPage()
      : const LoginPetugasPage();

  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: startPage,
  ));
}