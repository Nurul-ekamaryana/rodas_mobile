import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_colors.dart';
import '../services/auth_service.dart';

class SurveyFormPage extends StatefulWidget {
  final Map<String, dynamic> assignment;
  final Uint8List imageBytes;
  final double? neoLat;
  final double? neoLng;
  final int satellites;

  const SurveyFormPage({
    super.key,
    required this.assignment,
    required this.imageBytes,
    this.neoLat,
    this.neoLng,
    required this.satellites,
  });

  @override
  State<SurveyFormPage> createState() => _SurveyFormPageState();
}

class _SurveyFormPageState extends State<SurveyFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _latController;
  late final TextEditingController _lngController;
  final TextEditingController _descriptionController = TextEditingController();

  String _condition = 'rusak_ringan';
  String _damageType = 'Jalan Berlubang';
  String _severity = 'sedang';
  bool _isSubmitting = false;

  final List<Map<String, String>> _conditionOptions = const [
    {'value': 'baik', 'label': 'Baik'},
    {'value': 'sedang', 'label': 'Sedang'},
    {'value': 'rusak_ringan', 'label': 'Rusak Ringan'},
    {'value': 'rusak_berat', 'label': 'Rusak Berat'},
  ];

  final List<String> _damageTypes = const [
    'Jalan Berlubang',
    'Retak Buaya',
    'Ambles / Penurunan',
    'Bergelombang',
    'Longsor / Bahu Rusak',
    'Lainnya',
  ];

  final List<String> _severities = const ['ringan', 'sedang', 'berat'];

  @override
  void initState() {
    super.initState();
    final lat = widget.neoLat ?? -6.571500;
    final lng = widget.neoLng ?? 107.758700;
    _latController = TextEditingController(text: lat.toStringAsFixed(6));
    _lngController = TextEditingController(text: lng.toStringAsFixed(6));
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitSurvey() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final assignmentId = widget.assignment['id'];

      final currentStatus =
          (widget.assignment['status'] ?? '').toString().toLowerCase();
      if (currentStatus == 'assigned' || currentStatus.isEmpty) {
        await http.post(
          Uri.parse(
            '${AuthService.baseUrl}/petugas/assignments/$assignmentId/start',
          ),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
      }

      final uri = Uri.parse(
        '${AuthService.baseUrl}/petugas/assignments/$assignmentId/surveys',
      );

      final request = http.MultipartRequest('POST', uri)
        ..headers['Accept'] = 'application/json'
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['condition'] = _condition
        ..fields['damage_type'] = _damageType
        ..fields['severity'] = _severity
        ..fields['description'] = _descriptionController.text.trim()
        ..fields['latitude'] = _latController.text.trim()
        ..fields['longitude'] = _lngController.text.trim()
        ..files.add(
          http.MultipartFile.fromBytes(
            'image',
            widget.imageBytes,
            filename: 'survey_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        );

      final streamed =
          await request.send().timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed);

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan survei berhasil disimpan!')),
        );
        Navigator.pop(context, true);
      } else {
        _showError(
            data['message'] ?? 'Gagal menyimpan (${response.statusCode})');
      }
    } catch (e) {
      _showError('Gagal mengirim ke server: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  InputDecoration _inputStyle(String label, {IconData? icon, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon, size: 18) : null,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      isDense: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final assignmentId = widget.assignment['id'] ?? '-';
    final isFromNeo6m = widget.neoLat != null && widget.neoLng != null;

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      appBar: AppBar(
        backgroundColor: AppColors.navyHero,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Form Laporan Survei #$assignmentId',
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kartu Foto & Lokasi
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bukti Foto & Koordinat',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        widget.imageBytes,
                        height: 185,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isFromNeo6m
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isFromNeo6m
                              ? const Color(0xFF10B981).withOpacity(0.3)
                              : AppColors.orangePrimary.withOpacity(0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.satellite_alt_rounded,
                            size: 18,
                            color: isFromNeo6m
                                ? const Color(0xFF059669)
                                : AppColors.orangePrimary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isFromNeo6m
                                  ? 'Koordinat otomatis dari GPS NEO-6M (Sat: ${widget.satellites})'
                                  : 'NEO-6M belum lock (Sat: ${widget.satellites}). Memakai koordinat sementara (bisa diedit manual).',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _latController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true, signed: true),
                            decoration: _inputStyle('Latitude'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Wajib diisi'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _lngController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true, signed: true),
                            decoration: _inputStyle('Longitude'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Wajib diisi'
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Kartu Detail Kondisi Jalan
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detail Kondisi Jalan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _condition,
                      decoration: _inputStyle(
                        'Kondisi Jalan',
                        icon: Icons.add_road_rounded,
                      ),
                      items: _conditionOptions
                          .map((e) => DropdownMenuItem(
                                value: e['value'],
                                child: Text(e['label']!),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _condition = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _damageType,
                      decoration: _inputStyle(
                        'Jenis Kerusakan',
                        icon: Icons.warning_amber_rounded,
                      ),
                      items: _damageTypes
                          .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _damageType = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _severity,
                      decoration: _inputStyle(
                        'Tingkat Keparahan',
                        icon: Icons.speed_rounded,
                      ),
                      items: _severities
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(e.toUpperCase()),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _severity = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: _inputStyle(
                        'Deskripsi / Catatan Lapangan',
                        hint: 'Contoh: Lubang sedalam ±10 cm di lajur kiri...',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitSurvey,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    _isSubmitting
                        ? 'Menyimpan...'
                        : 'Simpan Laporan Survei',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orangePrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}