import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_colors.dart';
import '../services/auth_service.dart';
import '../services/petugas_service.dart';
import '../widgets/dashboard/dashboard_header.dart';
import '../widgets/dashboard/modern_bottom_nav.dart';
import 'login_petugas_page.dart';
import 'tabs/dashboard_home_tab.dart';
import 'tabs/laporan_tab.dart';
import 'tabs/penugasan_tab.dart';
import 'tabs/peta_tab.dart';
import 'tabs/profil_tab.dart';

class PetugasDashboardPage extends StatefulWidget {
  const PetugasDashboardPage({super.key});

  @override
  State<PetugasDashboardPage> createState() => _PetugasDashboardPageState();
}

class _PetugasDashboardPageState extends State<PetugasDashboardPage> {
  final _petugasService = PetugasService();
  int _selectedIndex = 0;
  bool _isLoadingData = true;

  String nama = '';
  String email = '';
  String username = '';
  String notlp = '';
  String alamat = '';

  List<dynamic> _assignments = [];
  List<dynamic> _reports = [];
  List<dynamic> _handlings = [];
  List<dynamic> _surveys = [];
  List<dynamic> _roads = [];
  String? _roadsError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadDashboardData();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      nama = prefs.getString('nama') ?? '-';
      email = prefs.getString('email') ?? '-';
      username = prefs.getString('username') ?? '-';
      notlp = prefs.getString('notlp') ?? '-';
      alamat = prefs.getString('alamat') ?? '-';
    });
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoadingData = true);
    try {
      final result = await _petugasService.fetchDashboardData();
      if (!mounted) return;
      setState(() {
        _assignments = result['assignments'] ?? [];
        _reports = result['reports'] ?? [];
        _handlings = result['handlings'] ?? [];
        _surveys = result['surveys'] ?? [];
        _roads = result['roads'] ?? [];
        _roadsError = result['roadsError'] as String?;
      });
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPetugasPage()),
    );
  }

  List<dynamic> get _allLaporan => [..._surveys, ..._reports];

  int get _penugasanSelesai => _assignments.where((item) {
        final s = (item['status'] ?? item['status_tugas'] ?? '')
            .toString()
            .toLowerCase();
        return s == 'selesai' || s == 'completed';
      }).length;

  int get _penugasanAktif => _assignments.length - _penugasanSelesai;

  int get _penugasanAssignedCount => _assignments.where((item) {
        final s = (item['status'] ?? item['status_tugas'] ?? '')
            .toString()
            .toLowerCase();
        return s == 'assigned';
      }).length;

  int get _laporanPending => _allLaporan.where((item) {
        final s = (item['verification_status'] ??
                item['status_verifikasi'] ??
                item['status'] ??
                '')
            .toString()
            .toLowerCase();
        return s == 'pending' || s == 'menunggu' || s == 'menunggu_verifikasi';
      }).length;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardHomeTab(
        nama: nama,
        isLoading: _isLoadingData,
        totalLaporan: _allLaporan.length,
        laporanPending: _laporanPending,
        penugasanAktif: _penugasanAktif,
        penugasanSelesai: _penugasanSelesai,
        penangananBerjalan: _handlings.length,
        onRefresh: _loadDashboardData,
        onOpenMap: () => setState(() => _selectedIndex = 1),
        onViewReports: () => setState(() => _selectedIndex = 3),
      ),
      PetaTab(items: _allLaporan, roads: _roads, roadsError: _roadsError),
      PenugasanTab(
        items: _assignments,
        isLoading: _isLoadingData,
        onRefresh: _loadDashboardData,
      ),
      LaporanTab(
        items: _allLaporan,
        isLoading: _isLoadingData,
        onRefresh: _loadDashboardData,
        onDeleteReport: _petugasService.deleteReport,
      ),
      ProfilTab(
        nama: nama,
        email: email,
        username: username,
        notlp: notlp,
        alamat: alamat,
        onLogout: _logout,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      body: SafeArea(
        child: Column(
          children: [
            DashboardHeader(
              nama: nama,
              notificationCount: _penugasanAssignedCount,
              onMenuTap: () => setState(() => _selectedIndex = 0),
              onNotificationTap: () => setState(() => _selectedIndex = 2),
              onAvatarTap: () => setState(() => _selectedIndex = 4),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: pages,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ModernBottomNav(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        assignedCount: _penugasanAssignedCount,
        laporanCount: _allLaporan.length,
      ),
    );
  }
}
