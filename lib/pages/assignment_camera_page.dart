import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme/app_colors.dart';
import 'survey_form_page.dart';

class AssignmentCameraPage extends StatefulWidget {
  final Map<String, dynamic> assignment;

  const AssignmentCameraPage({super.key, required this.assignment});

  @override
  State<AssignmentCameraPage> createState() => _AssignmentCameraPageState();
}

class _AssignmentCameraPageState extends State<AssignmentCameraPage> {
  final TextEditingController _ipController =
      TextEditingController(text: 'http://192.168.100.18');
  final MapController _mapController = MapController();
  final ImagePicker _picker = ImagePicker();

  http.Client? _streamClient;
  StreamSubscription<List<int>>? _streamSub;
  Timer? _gpsTimer;

  Uint8List? _liveFrame;
  String? _streamError;
  bool _isConnecting = false;
  DateTime _lastUiUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  bool _isCapturing = false;
  Uint8List? _capturedImage;
  String? _capturedLocationLabel;

  double? _currentLat;
  double? _currentLng;
  int _satellites = 0;
  String _locationSource = 'Mencari...';
  String _locationStatus = 'Mengambil lokasi GPS...';
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
    _gpsTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _fetchLocation(silent: true),
    );
    _startMjpegStream();
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    _stopMjpegStream();
    _ipController.dispose();
    super.dispose();
  }

  String get _cleanBaseUrl =>
      _ipController.text.trim().replaceAll(RegExp(r'/+$'), '');

  void _stopMjpegStream() {
    _streamSub?.cancel();
    _streamSub = null;
    _streamClient?.close();
    _streamClient = null;
  }

  Future<void> _startMjpegStream() async {
    _stopMjpegStream();
    setState(() {
      _isConnecting = true;
      _streamError = null;
      _liveFrame = null;
    });

    final client = http.Client();
    _streamClient = client;

    try {
      final request =
          http.Request('GET', Uri.parse('$_cleanBaseUrl:81/stream'));
      final response =
          await client.send(request).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        if (!mounted) return;
        setState(() {
          _isConnecting = false;
          _streamError = 'HTTP ${response.statusCode} dari ESP32-CAM';
        });
        return;
      }

      final List<int> buffer = [];
      int searchPos = 0;

      _streamSub = response.stream.listen(
        (chunk) {
          buffer.addAll(chunk);
          if (buffer.length > 1024 * 1024) {
            buffer.clear();
            searchPos = 0;
            return;
          }

          int start = -1;
          for (int i = 0; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD8) {
              start = i;
              break;
            }
          }
          if (start == -1) {
            buffer.clear();
            searchPos = 0;
            return;
          }
          if (start > 0) {
            buffer.removeRange(0, start);
            searchPos = 2;
          }

          int end = -1;
          final scanFrom = searchPos < 2 ? 2 : searchPos;
          for (int i = scanFrom; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD9) {
              end = i + 2;
              break;
            }
          }

          if (end == -1) {
            searchPos = buffer.length > 2 ? buffer.length - 2 : 2;
            return;
          }

          final frame = Uint8List.fromList(buffer.sublist(0, end));
          buffer.removeRange(0, end);
          searchPos = 0;

          final now = DateTime.now();
          if (mounted &&
              now.difference(_lastUiUpdate).inMilliseconds >= 120) {
            _lastUiUpdate = now;
            setState(() {
              _isConnecting = false;
              _liveFrame = frame;
            });
          }
        },
        onError: (e) {
          if (!mounted) return;
          setState(() {
            _isConnecting = false;
            _streamError = 'Koneksi stream terputus: $e';
          });
        },
        onDone: () {
          if (!mounted) return;
          setState(() => _isConnecting = false);
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isConnecting = false;
        _streamError =
            'ESP32-CAM offline.\nKamu tetap bisa foto pakai Kamera HP / Emulator.';
      });
    }
  }

  Future<void> _fetchLocation({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoadingLocation = true;
        _locationStatus = 'Mengambil lokasi GPS...';
      });
    }

    // 1. Coba GPS NEO-6M dari ESP32-CAM terlebih dahulu
    try {
      final res = await http
          .get(Uri.parse('$_cleanBaseUrl/gps'))
          .timeout(const Duration(seconds: 3));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final int sat = (data['satellites'] ?? 0) as int;
        if (data['valid'] == true) {
          final lat = (data['lat'] as num).toDouble();
          final lng = (data['lng'] as num).toDouble();

          if (!mounted) return;
          setState(() {
            _currentLat = lat;
            _currentLng = lng;
            _satellites = sat;
            _locationSource = 'NEO-6M (Sat: $sat)';
            _locationStatus =
                'Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)}';
            _isLoadingLocation = false;
          });
          _mapController.move(LatLng(lat, lng), 16);
          return;
        }
      }
    } catch (_) {}

    // 2. Fallback ke GPS HP / Emulator jika ESP32-CAM offline atau belum lock
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _locationSource = 'GPS Nonaktif';
          _locationStatus = 'Nyalakan GPS di perangkat / emulator.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locationSource = 'Izin Ditolak';
          _locationStatus = 'Izin lokasi HP ditolak.';
        });
        return;
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          timeLimit: const Duration(seconds: 6),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        if (!mounted) return;
        setState(() {
          _locationSource = 'Menunggu';
          _locationStatus = 'Lokasi HP/Emulator belum tersedia.';
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _currentLat = pos!.latitude;
        _currentLng = pos.longitude;
        _satellites = 0;
        _locationSource = 'GPS HP';
        _locationStatus =
            'Lat: ${pos.latitude.toStringAsFixed(6)}, Lng: ${pos.longitude.toStringAsFixed(6)}';
      });
      _mapController.move(LatLng(pos.latitude, pos.longitude), 16);
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationStatus = 'Gagal mengambil lokasi: $e');
    } finally {
      if (mounted && !silent) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _captureFromDeviceCamera() async {
    setState(() => _isCapturing = true);
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1280,
      );
      if (photo == null) return;

      final bytes = await photo.readAsBytes();
      await _fetchLocation();

      final lokasiLabel = _currentLat != null && _currentLng != null
          ? '$_locationSource • Lat: ${_currentLat!.toStringAsFixed(6)}, Lng: ${_currentLng!.toStringAsFixed(6)}'
          : _locationStatus;

      if (!mounted) return;
      setState(() {
        _capturedImage = bytes;
        _capturedLocationLabel = lokasiLabel;
      });
      _showMessage('Foto dari kamera perangkat berhasil diambil!');
    } catch (e) {
      _showMessage('Gagal membuka kamera perangkat: $e');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _captureSnapshot() async {
    await _fetchLocation();

    final lokasiLabel = _currentLat != null && _currentLng != null
        ? '$_locationSource • Lat: ${_currentLat!.toStringAsFixed(6)}, Lng: ${_currentLng!.toStringAsFixed(6)}'
        : _locationStatus;

    // Jika live stream ESP32-CAM aktif, ambil langsung frame terakhir
    if (_liveFrame != null) {
      setState(() {
        _capturedImage = Uint8List.fromList(_liveFrame!);
        _capturedLocationLabel = lokasiLabel;
      });
      _showMessage('Foto & lokasi berhasil diambil!');
      return;
    }

    // Coba /capture ESP32-CAM; jika tidak terhubung, otomatis buka kamera HP/Emulator
    setState(() => _isCapturing = true);
    try {
      final res = await http
          .get(Uri.parse('$_cleanBaseUrl/capture'))
          .timeout(const Duration(seconds: 3));

      if (res.statusCode == 200) {
        setState(() {
          _capturedImage = res.bodyBytes;
          _capturedLocationLabel = lokasiLabel;
        });
        _showMessage('Foto dari ESP32-CAM berhasil diambil!');
        return;
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _isCapturing = false);
    }

    // Fallback ke kamera emulator / HP
    await _captureFromDeviceCamera();
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildCameraPreview() {
    if (_liveFrame != null) {
      return Image.memory(
        _liveFrame!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }
    if (_isConnecting) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off_outlined,
                color: Colors.white38, size: 36),
            const SizedBox(height: 8),
            Text(
              _streamError ?? 'Kamera belum terhubung.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.assignment['id'] ?? '-';
    final status = (widget.assignment['status'] ?? 'assigned').toString();
    final hasFix = _currentLat != null && _currentLng != null;
    final isLive = _liveFrame != null;
    final mapCenter = hasFix
        ? LatLng(_currentLat!, _currentLng!)
        : const LatLng(-6.5715, 107.7587);

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      appBar: AppBar(
        backgroundColor: AppColors.navyHero,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Tugas Survei #$id',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                status,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Kartu GPS & Peta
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: hasFix
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 20,
                          color: hasFix
                              ? const Color(0xFF059669)
                              : AppColors.orangePrimary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Lokasi Survei',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _locationSource,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _locationStatus,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed:
                            _isLoadingLocation ? null : () => _fetchLocation(),
                        icon: const Icon(Icons.refresh_rounded),
                        color: AppColors.navyHero,
                        tooltip: 'Perbarui Lokasi',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 170,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: mapCenter,
                        initialZoom: hasFix ? 16 : 13,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.pupr.rodas_mobile',
                        ),
                        if (hasFix)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(_currentLat!, _currentLng!),
                                width: 40,
                                height: 40,
                                child: const Icon(
                                  Icons.location_pin,
                                  color: Colors.red,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kartu Kamera
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.videocam_rounded,
                          size: 20, color: AppColors.navyHero),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Kamera ESP32-CAM / Perangkat',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isLive
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: isLive
                                  ? const Color(0xFF16A34A)
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isLive ? 'ESP32 LIVE' : 'OFFLINE',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isLive
                                    ? const Color(0xFF16A34A)
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ipController,
                          style: const TextStyle(fontSize: 13),
                          decoration: InputDecoration(
                            labelText: 'Alamat IP ESP32-CAM',
                            hintText: 'http://192.168.x.x',
                            prefixIcon: const Icon(Icons.wifi, size: 18),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () {
                            _startMjpegStream();
                            _fetchLocation();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accentBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Hubungkan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildCameraPreview(),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: _isCapturing ? null : _captureSnapshot,
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: Text(
                        _isCapturing ? 'Mengambil foto...' : 'Ambil Foto Jalan',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyHero,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed:
                          _isCapturing ? null : _captureFromDeviceCamera,
                      icon: const Icon(Icons.phone_android_rounded, size: 18),
                      label: const Text(
                        'Pakai Kamera HP / Emulator',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navyHero,
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Kartu Hasil Foto & Tombol Form
            if (_capturedImage != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Hasil Foto Survei',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _capturedImage!,
                        height: 200,
                        fit: BoxFit.cover,
                      ),
                    ),
                    if (_capturedLocationLabel != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.my_location_rounded,
                                size: 18, color: AppColors.accentBlue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Lokasi Foto:\n$_capturedLocationLabel',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final saved = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SurveyFormPage(
                                assignment: widget.assignment,
                                imageBytes: _capturedImage!,
                                neoLat: _currentLat,
                                neoLng: _currentLng,
                                satellites: _satellites,
                              ),
                            ),
                          );
                          if (saved == true && mounted) {
                            Navigator.pop(context, true);
                          }
                        },
                        icon: const Icon(Icons.edit_document),
                        label: const Text(
                          'Lanjut Isi Form Laporan Survei',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orangePrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}