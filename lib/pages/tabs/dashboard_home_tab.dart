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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.navyHero,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RODAS PUPR • KABUPATEN SUBANG',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Color(0xFF93C5FD),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: Color(0xFFCBD5E1),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatTodayIndo(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Selamat datang,\n${nama.isEmpty ? 'Petugas' : nama}',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pantau kondisi jaringan jalan, laporan lapangan, dan tindak lanjut penanganan dari satu ringkasan operasional.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFCBD5E1),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: onOpenMap,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text(
                      'Buka peta kondisi jalan',
                      style: TextStyle(fontWeight: FontWeight.w700),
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
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ringkasan Operasional',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Text(
                  'Hari ini',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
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