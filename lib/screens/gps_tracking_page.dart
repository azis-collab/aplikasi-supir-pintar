import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';

class GpsTrackingPage extends StatefulWidget {
  const GpsTrackingPage({super.key});

  @override
  State<GpsTrackingPage> createState() => _GpsTrackingPageState();
}

class _GpsTrackingPageState extends State<GpsTrackingPage> {
  bool _isTracking = false;
  bool _autoCenter = true;
  bool _showPathList = false;
  StreamSubscription<Position>? _uiSubscription;
  final MapController _mapController = MapController();
  final DateFormat _timeFormat = DateFormat('HH:mm:ss');

  // Default Jakarta center if no position yet
  static const LatLng _defaultCenter = LatLng(-6.175392, 106.827153);

  @override
  void initState() {
    super.initState();
    _checkCurrentTrackingState();
  }

  void _checkCurrentTrackingState() {
    _isTracking = LocationService.isTracking;

    _uiSubscription = LocationService.stream.listen((Position position) {
      if (mounted) {
        setState(() {});
        if (_autoCenter) {
          _mapController.move(
            LatLng(position.latitude, position.longitude),
            _mapController.camera.zoom,
          );
        }
      }
    });
  }

  void _startTracking() async {
    bool success = await LocationService.startTracking(intervalSeconds: 3, distanceFilter: 0);
    if (!mounted) return;

    if (success) {
      setState(() {
        _isTracking = true;
      });
      final pos = LocationService.lastKnownPosition;
      if (pos != null) {
        _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengaktifkan GPS. Pastikan Izin Lokasi & GPS HP aktif.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _stopTracking() {
    LocationService.stopTracking();
    setState(() {
      _isTracking = false;
    });
  }

  void _clearPath() {
    setState(() {
      LocationService.clearPath();
    });
  }

  void _centerOnCurrentPosition() {
    final pos = LocationService.lastKnownPosition;
    if (pos != null) {
      _mapController.move(LatLng(pos.latitude, pos.longitude), 16.5);
      setState(() {
        _autoCenter = true;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada koordinat lokasi terkini.')),
      );
    }
  }

  @override
  void dispose() {
    _uiSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lastPos = LocationService.lastKnownPosition;
    final pathHistory = LocationService.pathHistory;
    final roadSnappedPoints = LocationService.roadSnappedPath;
    final pathHistoryReversed = pathHistory.reversed.toList();
    final totalDistanceKm = (LocationService.totalDistanceMeters / 1000).toStringAsFixed(2);
    final lastTimeStr = LocationService.lastUpdateTimestamp != null
        ? _timeFormat.format(LocationService.lastUpdateTimestamp!)
        : '-';

    final LatLng currentCenter = lastPos != null
        ? LatLng(lastPos.latitude, lastPos.longitude)
        : _defaultCenter;

    // Use OSRM road-snapped polyline points if available, otherwise raw GPS coordinates
    final List<LatLng> displayPolylinePoints = roadSnappedPoints.length >= 2
        ? roadSnappedPoints
        : pathHistory.map((p) => LatLng(p.latitude, p.longitude)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lacak GPS & Route Match (OSRM)'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_showPathList ? Icons.map : Icons.format_list_bulleted),
            onPressed: () {
              setState(() {
                _showPathList = !_showPathList;
              });
            },
            tooltip: _showPathList ? 'Tampilkan Peta' : 'Tampilkan Daftar Lintasan',
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearPath,
            tooltip: 'Hapus Histori Lintasan',
          ),
        ],
      ),
      body: Column(
        children: [
          // Bar Kontrol & Status
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isTracking ? null : _startTracking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Mulai Lacak GPS (3s)', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isTracking ? _stopTracking : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop Lacak', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Badge Status Koneksi GPS & OSRM
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _isTracking ? Colors.green.shade50 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isTracking ? Colors.green.shade400 : Colors.grey.shade400,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isTracking ? Icons.alt_route : Icons.sensors_off,
                            color: _isTracking ? Colors.green.shade700 : Colors.grey,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isTracking ? 'Road-Lock OSRM: Aktif' : 'GPS Tidak Aktif',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _isTracking ? Colors.green.shade900 : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Update: $lastTimeStr | Titik Jalan: ${displayPolylinePoints.length}',
                        style: const TextStyle(fontSize: 11, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tampilan Utama: Peta OpenStreetMap ATAU Daftar Lintasan
          Expanded(
            child: _showPathList
                ? _buildPathListView(pathHistoryReversed)
                : Stack(
                    children: [
                      // Component OpenStreetMap
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: currentCenter,
                          initialZoom: 16.0,
                          minZoom: 3.0,
                          maxZoom: 18.0,
                          onPositionChanged: (pos, hasGesture) {
                            if (hasGesture && _autoCenter) {
                              setState(() {
                                _autoCenter = false;
                              });
                            }
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.aplikasi_supir',
                          ),
                          // Garis lintasan perjalanan terkunci di jalan (OSRM Polyline)
                          if (displayPolylinePoints.length > 1)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: displayPolylinePoints,
                                  strokeWidth: 5.0,
                                  color: Colors.blueAccent.shade700,
                                ),
                              ],
                            ),
                          // Marker Posisi Kendaraan Bus
                          MarkerLayer(
                            markers: [
                              if (lastPos != null)
                                Marker(
                                  point: LatLng(lastPos.latitude, lastPos.longitude),
                                  width: 48,
                                  height: 48,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade900,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black38,
                                          blurRadius: 6,
                                          offset: Offset(0, 3),
                                        )
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.directions_bus,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),

                      // Overlay Informasi Koordinat di Atas Peta
                      Positioned(
                        top: 12,
                        left: 12,
                        right: 12,
                        child: Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          color: Colors.white.withValues(alpha: 0.92),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      lastPos != null
                                          ? 'Lat: ${lastPos.latitude.toStringAsFixed(5)}, Lon: ${lastPos.longitude.toStringAsFixed(5)}'
                                          : 'Mencari lokasi GPS...',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    Text(
                                      'Speed: ${(lastPos != null ? lastPos.speed * 3.6 : 0).toStringAsFixed(1)} km/h | Mode: Road-Match OSRM',
                                      style: const TextStyle(fontSize: 11, color: Colors.black87),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '$totalDistanceKm km',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Tombol Floating: Re-center & Zoom
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FloatingActionButton.small(
                              heroTag: 'recenter',
                              backgroundColor: _autoCenter ? Colors.blue : Colors.white,
                              foregroundColor: _autoCenter ? Colors.white : Colors.blue,
                              onPressed: _centerOnCurrentPosition,
                              tooltip: 'Kunci Posisi Bus',
                              child: const Icon(Icons.my_location),
                            ),
                            const SizedBox(height: 8),
                            FloatingActionButton.small(
                              heroTag: 'zoomIn',
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black87,
                              onPressed: () {
                                _mapController.move(
                                  _mapController.camera.center,
                                  _mapController.camera.zoom + 1,
                                );
                              },
                              child: const Icon(Icons.add),
                            ),
                            const SizedBox(height: 8),
                            FloatingActionButton.small(
                              heroTag: 'zoomOut',
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black87,
                              onPressed: () {
                                _mapController.move(
                                  _mapController.camera.center,
                                  _mapController.camera.zoom - 1,
                                );
                              },
                              child: const Icon(Icons.remove),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPathListView(List<Position> pathHistoryReversed) {
    if (pathHistoryReversed.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: const Text('Belum ada titik lintasan tercatat.', style: TextStyle(color: Colors.grey)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: pathHistoryReversed.length > 50 ? 50 : pathHistoryReversed.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final pos = pathHistoryReversed[index];
        final timeStr = _timeFormat.format(pos.timestamp);
        final isLatest = index == 0;

        return Container(
          color: isLatest ? Colors.blue.shade50 : Colors.white,
          child: ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 12,
              backgroundColor: isLatest ? Colors.blue : Colors.grey.shade400,
              child: Text(
                '${pathHistoryReversed.length - index}',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              'Lat: ${pos.latitude.toStringAsFixed(6)}, Lon: ${pos.longitude.toStringAsFixed(6)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isLatest ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            subtitle: Text(
              'Waktu: $timeStr | Speed: ${(pos.speed * 3.6).toStringAsFixed(1)} km/h | Akurasi: ±${pos.accuracy.toStringAsFixed(1)}m',
              style: const TextStyle(fontSize: 11),
            ),
          ),
        );
      },
    );
  }
}
