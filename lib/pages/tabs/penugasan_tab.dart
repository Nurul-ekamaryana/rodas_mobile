import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../assignment_camera_page.dart';

class PenugasanTab extends StatelessWidget {
  final List<dynamic> items;
  final bool isLoading;
  final Future<void> Function() onRefresh;

  const PenugasanTab({
    super.key,
    required this.items,
    required this.isLoading,
    required this.onRefresh,
  });

  Future<void> _openCameraPage(BuildContext context, dynamic item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentCameraPage(
          assignment: Map<String, dynamic>.from(item),
        ),
      ),
    );
    await onRefresh();
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }

  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'selesai':
        return const Color(0xFFECFDF5);
      case 'in_progress':
        return const Color(0xFFFFF7ED);
      default:
        return const Color(0xFFEFF6FF);
    }
  }

  Color _statusFg(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'selesai':
        return const Color(0xFF059669);
      case 'in_progress':
        return AppColors.orangePrimary;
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
                  child: Column(
                    children: [
                      Icon(Icons.assignment_turned_in_outlined,
                          size: 48, color: AppColors.textMuted),
                      SizedBox(height: 10),
                      Text(
                        'Belum ada penugasan untuk akun ini.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  final assignedCount = items.where((item) {
                    final s = (item['status'] ?? item['status_tugas'] ?? '')
                        .toString()
                        .toLowerCase();
                    return s == 'assigned';
                  }).length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Penugasan Surveyor',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Ketuk tugas untuk membuka kamera & GPS',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.navyHero,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${items.length} Tugas',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (assignedCount > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.orangePrimary.withOpacity(0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.orangePrimary
                                      .withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.notifications_active_rounded,
                                  size: 18,
                                  color: AppColors.orangePrimary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Ada $assignedCount tugas baru (assigned) yang perlu disurvei.',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                }

                final item = items[index - 1];
                final id = (item['id'] ?? '-').toString();
                final mainTitle = (item['damage_report']?['damage_type'] ??
                        item['damage_report']?['tingkat_kerusakan'] ??
                        item['catatan'] ??
                        'Penugasan #$id')
                    .toString();
                final roadName =
                    (item['road_segment']?['road_name'] ?? '').toString();
                final status =
                    (item['status'] ?? item['status_tugas'] ?? '-').toString();
                final rawDate =
                    (item['tenggat_waktu'] ?? item['created_at'] ?? '')
                        .toString();
                final date = _formatDate(rawDate);
                final surveysCount = item['surveys_count'] ?? 0;

                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openCameraPage(context, item),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _statusBg(status),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.assignment_rounded,
                                  size: 20,
                                  color: _statusFg(status),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mainTitle,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (roadName.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        roadName,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusBg(status),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _statusFg(status),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1, color: AppColors.cardBorder),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (date.isNotEmpty) ...[
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 13,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  date,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              const Icon(
                                Icons.fact_check_outlined,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$surveysCount survei',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const Spacer(),
                              const Row(
                                children: [
                                  Icon(
                                    Icons.videocam_rounded,
                                    size: 15,
                                    color: AppColors.accentBlue,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Buka Kamera',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accentBlue,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 11,
                                    color: AppColors.accentBlue,
                                  ),
                                ],
                              ),
                            ],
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