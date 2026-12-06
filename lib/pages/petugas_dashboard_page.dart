import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_colors.dart';
import '../services/auth_service.dart';
import '../services/petugas_service.dart';
import '../widgets/dashboard/dashboard_header.dart';
import 'login_petugas_page.dart';
import 'tabs/dashboard_home_tab.dart';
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

  int get _penugasanSelesai => _assignments.where((item) {
        final s = (item['status'] ?? item['status_tugas'] ?? '')
            .toString()
            .toLowerCase();
        return s == 'selesai' || s == 'completed';
      }).length;

  int get _penugasanAktif => _assignments.length - _penugasanSelesai;

  int get _laporanPending => _reports.where((item) {
        final s = (item['status_verifikasi'] ?? item['status'] ?? '')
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
        totalLaporan: _reports.length,
        laporanPending: _laporanPending,
        penugasanAktif: _penugasanAktif,
        penugasanSelesai: _penugasanSelesai,
        penangananBerjalan: _handlings.length,
        onRefresh: _loadDashboardData,
        onOpenMap: () => setState(() => _selectedIndex = 1),
        onViewReports: () => setState(() => _selectedIndex = 3),
      ),
      const _PlaceholderTab(
        icon: Icons.map_outlined,
        title: 'Peta Kondisi Jalan',
        subtitle: 'Integrasi peta GIS ruas jalan Kabupaten Subang.',
      ),
      _ApiListTab(
        title: 'Penugasan Surveyor',
        emptyText: 'Belum ada penugasan untuk akun ini.',
        items: _assignments,
        isLoading: _isLoadingData,
        onRefresh: _loadDashboardData,
        isAssignment: true,
      ),
      _ApiListTab(
        title: 'Laporan Kerusakan',
        emptyText: 'Belum ada laporan kerusakan.',
        items: _reports,
        isLoading: _isLoadingData,
        onRefresh: _loadDashboardData,
        isAssignment: false,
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
              onMenuTap: () => setState(() => _selectedIndex = 0),
              onNotificationTap: () => setState(() => _selectedIndex = 3),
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.navyHero,
        unselectedItemColor: AppColors.textMuted,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            activeIcon: Icon(Icons.map_rounded),
            label: 'Peta',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment_rounded),
            label: 'Penugasan',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.description_outlined),
                if (_reports.isNotEmpty)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.orangePrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_reports.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Laporan',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _ApiListTab extends StatelessWidget {
  final String title;
  final String emptyText;
  final List<dynamic> items;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final bool isAssignment;

  const _ApiListTab({
    required this.title,
    required this.emptyText,
    required this.items,
    required this.isLoading,
    required this.onRefresh,
    required this.isAssignment,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: items.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Text(
                    emptyText,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  );
                }

                final item = items[index - 1];
                final mainTitle = isAssignment
                    ? (item['damage_report']?['tingkat_kerusakan'] ??
                            item['catatan'] ??
                            'Penugasan #${item['id']}')
                        .toString()
                    : (item['lokasi'] ??
                            item['nama_ruas'] ??
                            item['tingkat_kerusakan'] ??
                            'Laporan #${item['id']}')
                        .toString();

                final status = (item['status'] ??
                        item['status_tugas'] ??
                        item['status_verifikasi'] ??
                        '-')
                    .toString();

                final date = (item['tenggat_waktu'] ??
                        item['created_at'] ??
                        '')
                    .toString();

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mainTitle,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (date.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                date,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(
                          status,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentBlue,
                          ),
                        ),
                        backgroundColor: const Color(0xFFEFF6FF),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _PlaceholderTab({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.navyDark),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}