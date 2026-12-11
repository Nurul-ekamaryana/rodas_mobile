import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class ReportDetailPage extends StatefulWidget {
  final Map<String, dynamic> report;
  final Future<void> Function(int id) onDeleteReport;

  const ReportDetailPage({
    super.key,
    required this.report,
    required this.onDeleteReport,
  });

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  bool _isDeleting = false;

  Map<String, dynamic> get report => widget.report;

  Future<void> _confirmDelete() async {
    final id = int.tryParse((report['id'] ?? '').toString());
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID laporan tidak valid.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus laporan?'),
        content: Text(
          'Laporan #$id beserta foto terkait akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await widget.onDeleteReport(id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus laporan: $message'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  String _value(dynamic value, {String fallback = 'Tidak tersedia'}) {
    if (value == null || value.toString().trim().isEmpty) return fallback;
    return value.toString();
  }

  String _label(dynamic value) {
    final text = _value(value);
    if (text == 'Tidak tersedia') return text;
    return text
        .split('_')
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  Widget _detailCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: AppColors.accentBlue),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText(
            _value(value),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = _value(report['id'], fallback: '-');
    final condition = report['condition'] ?? report['kondisi'];
    final damageType = report['damage_type'] ??
        report['tingkat_kerusakan'] ??
        report['lokasi'];
    final status = report['verification_status'] ??
        report['status_verifikasi'] ??
        report['status'];
    final road = report['road_segment'];
    final assignment = report['assignment'];
    final latitude = report['latitude'] ?? report['lat'];
    final longitude = report['longitude'] ?? report['lng'];
    final roadName = road is Map ? road['road_name'] : null;
    final roadNumber = road is Map ? road['road_number'] : null;
    final assignmentStatus = assignment is Map ? assignment['status'] : null;
    final instruction = assignment is Map ? assignment['instruction'] : null;
    final coordinates =
        latitude == null || longitude == null ? null : '$latitude, $longitude';
    final title = _label(damageType ?? 'Laporan #$id');

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      appBar: AppBar(
        backgroundColor: AppColors.navyHero,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isDeleting)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else
            IconButton(
              onPressed: _confirmDelete,
              tooltip: 'Hapus laporan',
              icon: const Icon(Icons.delete_outline),
            ),
        ],
        title: const Text(
          'Detail Laporan',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Laporan #$id',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.indigoSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Status: ${_label(status)}',
                    style: const TextStyle(
                      color: AppColors.indigoPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _detailCard(
            title: 'Informasi survei',
            icon: Icons.fact_check_outlined,
            children: [
              _detailRow('Kondisi jalan', _label(condition)),
              _detailRow('Jenis temuan', _label(damageType)),
              _detailRow('Tingkat keparahan', _label(report['severity'])),
              _detailRow(
                'Tanggal survei',
                report['surveyed_at'] ?? report['created_at'],
              ),
              _detailRow('Deskripsi / catatan', report['description']),
            ],
          ),
          const SizedBox(height: 12),
          _detailCard(
            title: 'Lokasi',
            icon: Icons.location_on_outlined,
            children: [
              _detailRow('Ruas jalan', roadName),
              _detailRow('Nomor ruas', roadNumber),
              _detailRow('Koordinat (latitude, longitude)', coordinates),
            ],
          ),
          const SizedBox(height: 12),
          _detailCard(
            title: 'Informasi penugasan',
            icon: Icons.assignment_outlined,
            children: [
              _detailRow('Nomor penugasan', report['assignment_id']),
              _detailRow('Status penugasan', _label(assignmentStatus)),
              _detailRow('Instruksi', instruction),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
