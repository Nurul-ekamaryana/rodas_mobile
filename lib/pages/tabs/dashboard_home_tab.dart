import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/dashboard/operational_summary_grid.dart';
import '../../widgets/dashboard/report_trend_card.dart';
import '../../widgets/dashboard/road_condition_card.dart';

class DashboardHomeTab extends StatelessWidget {
  final String nama;
  final bool isLoading;
  final int totalLaporan;
  final int laporanPending;
  final int penugasanAktif;
  final int penugasanSelesai;
  final int penangananBerjalan;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenMap;
  final VoidCallback onViewReports;

  const DashboardHomeTab({
    super.key,
    required this.nama,
    required this.isLoading,
    required this.totalLaporan,
    required this.laporanPending,
    required this.penugasanAktif,
    required this.penugasanSelesai,
    required this.penangananBerjalan,
    required this.onRefresh,
    required this.onOpenMap,
    required this.onViewReports,
  });

  String _formatTodayIndo() {
    final now = DateTime.now();
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          // Hero Card dengan Gradient & Quick Actions
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.navyHero,
                  Color(0xFF1E3A8A),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navyHero.withOpacity(0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'RODAS PUPR • SUBANG',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: Color(0xFFBFDBFE),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: Color(0xFFCBD5E1),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatTodayIndo(),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Selamat datang,\n${nama.isEmpty ? 'Petugas' : nama}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pantau kondisi jaringan jalan, survei lapangan, dan tindak lanjut penanganan dalam satu ringkasan.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFCBD5E1),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: onOpenMap,
                          icon: const Icon(Icons.map_outlined, size: 17),
                          label: const Text(
                            'Peta Jalan',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.navyHero,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: OutlinedButton.icon(
                          onPressed: onViewReports,
                          icon: const Icon(Icons.description_outlined, size: 17),
                          label: const Text(
                            'Lihat Laporan',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.45),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Header Ringkasan Operasional
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan Operasional',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Pembaruan data survei & penugasan terkini',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              if (isLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Text(
                    'Hari ini',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          OperationalSummaryGrid(
            totalLaporan: totalLaporan,
            laporanPending: laporanPending,
            penugasanAktif: penugasanAktif,
            penugasanSelesai: penugasanSelesai,
            penangananBerjalan: penangananBerjalan,
          ),
          const SizedBox(height: 14),
          RoadConditionCard(onOpenMap: onOpenMap),
          const SizedBox(height: 14),
          ReportTrendCard(
            onViewReports: onViewReports,
            onVerifyTap: onViewReports,
          ),
        ],
      ),
    );
  }
}