import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../report_detail_page.dart';

class LaporanTab extends StatelessWidget {
  final List<dynamic> items;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final Future<void> Function(int id) onDeleteReport;

  const LaporanTab({
    super.key,
    required this.items,
    required this.isLoading,
    required this.onRefresh,
    required this.onDeleteReport,
  });

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
      case 'terverifikasi':
        return const Color(0xFFECFDF5);
      case 'rejected':
      case 'ditolak':
        return const Color(0xFFFEF2F2);
      default:
        return const Color(0xFFEFF6FF);
    }
  }

  Color _statusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
      case 'terverifikasi':
        return const Color(0xFF059669);
      case 'rejected':
      case 'ditolak':
        return const Color(0xFFDC2626);
      default:
        return AppColors.accentBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: items.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Center(
                  child: Text(
                    'Belum ada laporan kerusakan.',
                    style: TextStyle(color: AppColors.textMuted),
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
                  return const Text(
                    'Laporan Survei & Kerusakan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  );
                }

                final item = items[index - 1];
                final id = (item['id'] ?? '-').toString();
                final condition =
                    (item['condition'] ?? item['kondisi'] ?? '-').toString();
                final damageType = (item['damage_type'] ??
                        item['tingkat_kerusakan'] ??
                        item['lokasi'] ??
                        'Laporan #$id')
                    .toString();
                final severity = (item['severity'] ?? '-').toString();
                final description = (item['description'] ?? '').toString();
                final lat = item['latitude'] ?? item['lat'];
                final lng = item['longitude'] ?? item['lng'];
                final coord = (lat != null && lng != null) ? '$lat, $lng' : '-';
                final status = (item['verification_status'] ??
                        item['status_verifikasi'] ??
                        item['status'] ??
                        'pending')
                    .toString();
                final date = (item['surveyed_at'] ?? item['created_at'] ?? '')
                    .toString();

                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final deleted = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => ReportDetailPage(
                            report: Map<String, dynamic>.from(item as Map),
                            onDeleteReport: onDeleteReport,
                          ),
                        ),
                      );
                      if (deleted == true) await onRefresh();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '#$id • $damageType',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusBgColor(status),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _statusTextColor(status),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _InfoBadge(
                                icon: Icons.warning_amber_rounded,
                                text: 'Kondisi: $condition',
                              ),
                              _InfoBadge(
                                icon: Icons.speed,
                                text: 'Keparahan: $severity',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 15,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  coord,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              description,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                          if (date.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              date,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          const Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Lihat detail  ›',
                              style: TextStyle(
                                color: AppColors.accentBlue,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoBadge({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.navyHero),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
