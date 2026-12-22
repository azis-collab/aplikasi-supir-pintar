import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/passenger_trip_model.dart';

class TripMapPage extends StatelessWidget {
  final PassengerTripModel trip;

  const TripMapPage({
    super.key,
    required this.trip,
  });

  @override
  Widget build(BuildContext context) {
    final LatLng boardingPoint = LatLng(trip.latMasuk, trip.lngMasuk);
    final LatLng alightingPoint = (trip.latKeluar != null && trip.lngKeluar != null)
        ? LatLng(trip.latKeluar!, trip.lngKeluar!)
        : boardingPoint;

    final LatLng centerPoint = LatLng(
      (boardingPoint.latitude + alightingPoint.latitude) / 2,
      (boardingPoint.longitude + alightingPoint.longitude) / 2,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Peta Perjalanan Penumpang #${trip.passengerNumber}'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // Peta Visual OpenStreetMap
          FlutterMap(
            options: MapOptions(
              initialCenter: centerPoint,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.aplikasi_supir',
              ),
              // Garis Lintasan Perjalanan (Polyline)
              if (trip.latKeluar != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [boardingPoint, alightingPoint],
                      strokeWidth: 4.0,
                      color: Colors.blueAccent,
                    ),
                  ],
                ),
              // Marker Titik Masuk (Hijau) & Titik Keluar (Merah)
              MarkerLayer(
                markers: [
                  // Marker Titik Masuk (Boarding)
                  Marker(
                    point: boardingPoint,
                    width: 80,
                    height: 80,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Naik',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const Icon(Icons.location_on, color: Colors.green, size: 40),
                      ],
                    ),
                  ),
                  // Marker Titik Keluar (Alighting) jika sudah turun
                  if (trip.latKeluar != null)
                    Marker(
                      point: alightingPoint,
                      width: 80,
                      height: 80,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Turun',
                              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Icon(Icons.location_on, color: Colors.red, size: 40),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Kartu Detail Informasi Perjalanan di Bagian Bawah
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Penumpang #${trip.passengerNumber}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Tarif: Rp 2.000',
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        const Icon(Icons.arrow_downward, color: Colors.green, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Titik Naik (${trip.waktuMasuk}):\n(${trip.latMasuk.toStringAsFixed(5)}, ${trip.lngMasuk.toStringAsFixed(5)})',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (trip.waktuKeluar != null)
                      Row(
                        children: [
                          const Icon(Icons.arrow_upward, color: Colors.red, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Titik Turun (${trip.waktuKeluar}):\n(${trip.latKeluar!.toStringAsFixed(5)}, ${trip.lngKeluar!.toStringAsFixed(5)})',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
