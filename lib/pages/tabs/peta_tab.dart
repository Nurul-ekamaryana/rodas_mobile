import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_colors.dart';

class PetaTab extends StatefulWidget {
  final List<dynamic> items;
  final List<dynamic> roads;
  final String? roadsError;

  const PetaTab({
    super.key,
    this.items = const [],
    this.roads = const [],
    this.roadsError,
  });

  @override
  State<PetaTab> createState() => _PetaTabState();
}

class _PetaTabState extends State<PetaTab> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  String _selectedCondition = 'semua';
  bool _showLaporan = true;
  double _currentZoom = 9.0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _conditionColor(String condition) {
    switch (condition.toLowerCase()) {
      case 'baik':
        return const Color(0xFF16A34A);
      case 'sedang':
        return const Color(0xFFEAB308);
      case 'rusak_ringan':
        return const Color(0xFFF97316);
      case 'rusak_berat':
        return const Color(0xFFDC2626);
      default:
        return Colors.grey;
    }
  }

  List<dynamic> get _filteredItems {
    if (!_showLaporan) return [];
    final q = _searchController.text.trim().toLowerCase();

    return widget.items.where((item) {
      final lat =
          double.tryParse((item['latitude'] ?? item['lat'] ?? '').toString());
      final lng =
          double.tryParse((item['longitude'] ?? item['lng'] ?? '').toString());
      if (lat == null || lng == null) return false;

      final cond =
          (item['condition'] ?? item['kondisi'] ?? '').toString().toLowerCase();
      if (_selectedCondition != 'semua' && cond != _selectedCondition) {
        return false;
      }

      if (q.isNotEmpty) {
        final text = [
          item['damage_type'],
          item['description'],
          item['road_segment']?['road_name'],
          item['road_segment']?['road_number'],
          item['lokasi'],
        ].whereType<Object>().join(' ').toLowerCase();
        if (!text.contains(q)) return false;
      }

      return true;
    }).toList();
  }

  List<dynamic> get _filteredRoads {
    final q = _searchController.text.trim().toLowerCase();

    return widget.roads.where((feature) {
      if (feature is! Map) return false;
      final properties = feature['properties'];
      if (properties is! Map) return false;

      final condition =
          (properties['condition'] ?? '').toString().toLowerCase();
      if (_selectedCondition != 'semua' && condition != _selectedCondition) {
        return false;
      }

      if (q.isEmpty) return true;
      final text = [
        properties['NO_RUAS_1'],
        properties['NM_RUAS_1'],
      ].whereType<Object>().join(' ').toLowerCase();
      return text.contains(q);
    }).toList();
  }

  List<LatLng> _roadPoints(dynamic feature) {
    if (feature is! Map || feature['geometry'] is! Map) return [];
    final geometry = feature['geometry'] as Map;
    if (geometry['type'] != 'LineString' || geometry['coordinates'] is! List) {
      return [];
    }

    final coordinates = geometry['coordinates'] as List;
    final points = <LatLng>[];
    for (final coordinate in coordinates) {
      if (coordinate is! List || coordinate.length < 2) continue;
      final longitude = double.tryParse(coordinate[0].toString());
      final latitude = double.tryParse(coordinate[1].toString());
      if (latitude == null || longitude == null) continue;
      points.add(LatLng(latitude, longitude));
    }
    return points.length >= 2 ? points : [];
  }

  void _showItemDetail(dynamic item) {
    final id = (item['id'] ?? '-').toString();
    final damageType =
        (item['damage_type'] ?? item['tingkat_kerusakan'] ?? 'Survei #$id')
            .toString();
    final cond = (item['condition'] ?? item['kondisi'] ?? '-').toString();
    final severity = (item['severity'] ?? '-').toString();
    final status = (item['verification_status'] ??
            item['status_verifikasi'] ??
            item['status'] ??
            'pending')
        .toString();
    final lat = item['latitude'] ?? item['lat'] ?? '-';
    final lng = item['longitude'] ?? item['lng'] ?? '-';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '#$id • $damageType',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Kondisi: $cond'),
            Text('Keparahan: $severity'),
            Text('Status Verifikasi: $status'),
            Text('Koordinat: $lat, $lng'),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;
    final filteredRoads = _filteredRoads;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Peta Kondisi Jalan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Jaringan jalan dan laporan kerusakan di Kabupaten Subang.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),

          // Filter Panel
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Cari ruas / kerusakan',
                    hintText: 'Nomor atau nama ruas',
                    prefixIcon: Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCondition,
                        decoration: const InputDecoration(
                          labelText: 'Kondisi',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'semua', child: Text('Semua kondisi')),
                          DropdownMenuItem(value: 'baik', child: Text('Baik')),
                          DropdownMenuItem(
                              value: 'sedang', child: Text('Sedang')),
                          DropdownMenuItem(
                              value: 'rusak_ringan',
                              child: Text('Rusak Ringan')),
                          DropdownMenuItem(
                              value: 'rusak_berat', child: Text('Rusak Berat')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedCondition = v);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      selected: _showLaporan,
                      label: const Text('Laporan'),
                      onSelected: (v) => setState(() => _showLaporan = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Peta Subang + Marker + Tombol Zoom (+/-)
          Container(
            height: 320,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: const LatLng(-6.5715, 107.7587),
                    initialZoom: _currentZoom,
                    onPositionChanged: (pos, _) {
                      if (pos.zoom != null) _currentZoom = pos.zoom!;
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.pupr.rodas_mobile',
                    ),
                    PolylineLayer(
                      polylines: filteredRoads
                          .map((feature) {
                            final properties =
                                (feature as Map)['properties'] as Map;
                            final condition =
                                (properties['condition'] ?? '').toString();
                            return Polyline(
                              points: _roadPoints(feature),
                              color: _conditionColor(condition),
                              strokeWidth: 3,
                            );
                          })
                          .where((line) => line.points.length >= 2)
                          .toList(),
                    ),
                    MarkerLayer(
                      markers: filtered.map((item) {
                        final lat = double.parse(
                            (item['latitude'] ?? item['lat']).toString());
                        final lng = double.parse(
                            (item['longitude'] ?? item['lng']).toString());
                        final cond =
                            (item['condition'] ?? item['kondisi'] ?? '')
                                .toString();
                        final color = _conditionColor(cond);

                        return Marker(
                          point: LatLng(lat, lng),
                          width: 34,
                          height: 34,
                          child: GestureDetector(
                            onTap: () => _showItemDetail(item),
                            child: Container(
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                // Tombol Zoom + / - di pojok kiri atas seperti di web
                Positioned(
                  top: 10,
                  left: 10,
                  child: Column(
                    children: [
                      _ZoomButton(
                        icon: Icons.add,
                        onTap: () {
                          final next = (_currentZoom + 1).clamp(5.0, 18.0);
                          _mapController.move(
                            _mapController.camera.center,
                            next,
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                      _ZoomButton(
                        icon: Icons.remove,
                        onTap: () {
                          final next = (_currentZoom - 1).clamp(5.0, 18.0);
                          _mapController.move(
                            _mapController.camera.center,
                            next,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (widget.roadsError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Jaringan jalan gagal dimuat: ${widget.roadsError}',
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),

          // Legenda Kondisi
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Legenda kondisi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    _LegendItem(color: Color(0xFF16A34A), label: 'Baik'),
                    _LegendItem(color: Color(0xFFEAB308), label: 'Sedang'),
                    _LegendItem(
                        color: Color(0xFFF97316), label: 'Rusak Ringan'),
                    _LegendItem(color: Color(0xFFDC2626), label: 'Rusak Berat'),
                    _LegendItem(color: Colors.grey, label: 'Belum Dinilai'),
                    _LegendItem(
                        color: Color(0xFF2563EB), label: 'Laporan kerusakan'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ZoomButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
        ),
      ],
    );
  }
}
