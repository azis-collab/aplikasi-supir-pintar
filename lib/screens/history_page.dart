import 'package:flutter/material.dart';
import '../models/passenger_trip_model.dart';
import '../services/storage_service.dart';
import '../services/api_service.dart';
import 'trip_map_page.dart';

class HistoryPage extends StatefulWidget {
  final String idBus;
  final int shift;

  const HistoryPage({
    super.key,
    required this.idBus,
    required this.shift,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<PassengerTripModel> _completedTrips = [];
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    // Hanya tampilkan perjalanan penumpang yang SUDAH TURUN dalam 24 jam terakhir
    final allCompleted = StorageService.getCompletedTrips();
    final now = DateTime.now();

    final recentTrips = allCompleted.where((trip) {
      if (trip.idBus == widget.idBus && trip.shift == widget.shift) {
        try {
          final txTime = DateTime.parse(trip.waktuMasuk);
          final difference = now.difference(txTime);
          return difference.inHours < 24 && !difference.isNegative;
        } catch (e) {
          return true;
        }
      }
      return false;
    }).toList();

    setState(() {
      _completedTrips = recentTrips;
    });
  }

  Future<void> _syncPendingData() async {
    setState(() {
      _isSyncing = true;
    });

    final pendingTrips = _completedTrips.where((t) => !t.isSynced).toList();
    if (pendingTrips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua data histori penumpang turun sudah tersinkronisasi.'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        _isSyncing = false;
      });
      return;
    }

    int successCount = 0;
    for (var trip in pendingTrips) {
      bool success = await ApiService.kirimDataPenumpang({
        "shift": trip.shift,
        "latitude": trip.latMasuk,
        "longitude": trip.lngMasuk,
      });
      if (success) {
        await StorageService.updateTripSyncStatus(trip.idTrip, true);
        successCount++;
      }
    }

    _loadHistory();
    setState(() {
      _isSyncing = false;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sinkronisasi selesai: $successCount data trip penumpang dikirim ulang.'),
        backgroundColor: successCount > 0 ? Colors.green : Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _completedTrips.where((t) => !t.isSynced).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Histori Penumpang Turun (${widget.idBus})'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _isSyncing ? null : _syncPendingData,
            tooltip: 'Sinkronisasi Manual',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadHistory,
            tooltip: 'Muat Ulang',
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner Tombol Sinkronisasi Manual jika ada pending
          if (pendingCount > 0)
            Container(
              color: Colors.orange.shade100,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ada $pendingCount data tertunda',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSyncing ? null : _syncPendingData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    icon: _isSyncing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.sync, size: 14),
                    label: Text(_isSyncing ? 'Mengirim' : 'Kirim Ulang', style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),

          // Daftar Histori Penumpang Turun (Hanya muncul saat penumpang sudah turun)
          Expanded(
            child: _completedTrips.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada riwayat penumpang yang turun.\nHistori baru muncul setelah penumpang turun dari bus.',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    itemCount: _completedTrips.length,
                    padding: const EdgeInsets.all(12),
                    itemBuilder: (context, index) {
                      final trip = _completedTrips[index];

                      return Card(
                        elevation: 3,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const CircleAvatar(
                                        backgroundColor: Colors.green,
                                        child: Icon(Icons.person, color: Colors.white),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Penumpang No. ${trip.passengerNumber}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Rp 2.000',
                                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),
                              Row(
                                children: [
                                  const Icon(Icons.arrow_downward, color: Colors.green, size: 16),
                                  const SizedBox(width: 4),
                                  Text('Naik: ${trip.waktuMasuk}', style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.arrow_upward, color: Colors.red, size: 16),
                                  const SizedBox(width: 4),
                                  Text('Turun: ${trip.waktuKeluar ?? '-'}', style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        trip.isSynced ? Icons.cloud_done : Icons.cloud_off,
                                        size: 16,
                                        color: trip.isSynced ? Colors.green : Colors.orange,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        trip.isSynced ? 'Terkirim' : 'Offline',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: trip.isSynced ? Colors.green : Colors.orange,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Tombol Lihat Point GPS di Map
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => TripMapPage(trip: trip),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.map, size: 16),
                                    label: const Text('Lihat Titik di Map', style: TextStyle(fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.blueAccent,
                                      side: const BorderSide(color: Colors.blueAccent),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
