import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../models/transaction_model.dart';
import '../models/passenger_trip_model.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'history_page.dart';
import 'login_page.dart';
import 'gps_tracking_page.dart';
import 'reports_page.dart';

class CounterPage extends StatefulWidget {
  final String idSupir;
  final String idBus;
  final int shift;

  const CounterPage({
    super.key,
    required this.idSupir,
    required this.idBus,
    required this.shift,
  });

  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  int _totalMasuk = 0;
  int _totalKeluar = 0;
  bool _isOnline = true;
  StreamSubscription<Position>? _backgroundGpsStream;

  int get _penumpangDiDalam => (_totalMasuk - _totalKeluar) < 0 ? 0 : (_totalMasuk - _totalKeluar);
  int get _totalPendapatan => _totalKeluar * 2000; // Rp 2.000 per orang saat keluar

  final NumberFormat _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _restoreCountsFromHistory();
    _startBackgroundGpsTracking();
  }

  @override
  void dispose() {
    _backgroundGpsStream?.cancel();
    super.dispose();
  }

  void _startBackgroundGpsTracking() async {
    // GPS Tracking menyala otomatis dengan pembaruan cepat (tiap 3 detik) di background/foreground service
    await LocationService.startTracking(intervalSeconds: 3, distanceFilter: 0);
    _backgroundGpsStream = LocationService.stream.listen((Position position) {
      debugPrint("Auto GPS Tracking (Shift Aktif): Lat ${position.latitude}, Lng ${position.longitude}");
    }, onError: (e) {
      debugPrint("Auto GPS Tracking Error: $e");
    });
  }

  void _restoreCountsFromHistory() {
    final allTrips = StorageService.getAllTrips();
    int masuk = 0;
    int keluar = 0;
    for (var trip in allTrips) {
      if (trip.idBus == widget.idBus && trip.shift == widget.shift) {
        masuk++;
        if (trip.status == 'SUDAH_TURUN') {
          keluar++;
        }
      }
    }
    setState(() {
      _totalMasuk = masuk;
      _totalKeluar = keluar;
    });
  }

  Future<void> _recordAction(String jenisAksi) async {
    // Validasi: Tidak boleh menekan KELUAR jika tidak ada penumpang di dalam bus
    if (jenisAksi == 'KELUAR' && _penumpangDiDalam <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada penumpang di dalam bus! Catat penumpang MASUK terlebih dahulu.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // 1. Ambil koordinat GPS secara cepat
    final position = await LocationService.getCurrentLocation();

    if (!mounted) return;

    final String nowStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    if (jenisAksi == 'MASUK') {
      // PENUMPANG MASUK: Buat Trip Baru dengan Titik Masuk GPS
      final int passengerNum = _totalMasuk + 1;
      final String idTrip = 'TRIP_${DateTime.now().millisecondsSinceEpoch}';

      final newTrip = PassengerTripModel(
        idTrip: idTrip,
        passengerNumber: passengerNum,
        idBus: widget.idBus,
        idSupir: widget.idSupir,
        shift: widget.shift,
        status: 'DI_DALAM_BUS',
        waktuMasuk: nowStr,
        latMasuk: position.latitude,
        lngMasuk: position.longitude,
        isSynced: false,
      );

      await StorageService.saveTrip(newTrip);

      if (!mounted) return;
      setState(() {
        _totalMasuk++;
      });

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Penumpang #$passengerNum Naik | GPS Masuk dicatat.'),
          backgroundColor: Colors.green,
          duration: const Duration(milliseconds: 1200),
        ),
      );
    } else {
      // PENUMPANG KELUAR: Ambil trip aktif terlama & catat Titik Keluar GPS
      final activeTrips = StorageService.getActiveTrips(widget.idBus, widget.shift);
      PassengerTripModel? tripToComplete;
      
      if (activeTrips.isNotEmpty) {
        tripToComplete = activeTrips.last; // FIFO / trip terlama di bus
        tripToComplete.status = 'SUDAH_TURUN';
        tripToComplete.waktuKeluar = nowStr;
        tripToComplete.latKeluar = position.latitude;
        tripToComplete.lngKeluar = position.longitude;
        await StorageService.saveTrip(tripToComplete);
      }

      if (!mounted) return;
      setState(() {
        _totalKeluar++;
      });

      final currentEarnings = _totalKeluar * 2000;
      final pNum = tripToComplete != null ? tripToComplete.passengerNumber : _totalKeluar;

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Penumpang #$pNum Turun (+Rp 2.000) | Tersimpan di Histori & Map'),
          backgroundColor: Colors.indigo,
          duration: const Duration(seconds: 2),
        ),
      );

      // Kirim data ke API server di background
      if (tripToComplete != null) {
        ApiService.kirimDataPenumpang(tripToComplete.toJson()).then((success) async {
          if (success) {
            await StorageService.updateTripSyncStatus(tripToComplete!.idTrip, true);
          }
        });
      }
    }
  }

  void _showTeguranKlarifikasiDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Teguran Selisih Admin'),
          ],
        ),
        content: const Text(
          'Admin mendeteksi selisih penghitungan penumpang pada bus Anda. Silakan pilih alasan klarifikasi instan:',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _sendKlarifikasi('Lansia/Anak-anak');
            },
            child: const Text('Lansia / Anak-anak'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _sendKlarifikasi('Mesin Tap Rusak');
            },
            child: const Text('Mesin Tap Rusak'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _sendKlarifikasi('Penumpang Batal Naik');
            },
            child: const Text('Penumpang Batal Naik'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  void _sendKlarifikasi(String alasan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Klarifikasi terkirim ke Admin: "$alasan"'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Notifikasi Skorsing dari Admin Dashboard jika foto KM Awal/Akhir tidak dikirim keesokan harinya
  void _showSkorsNotificationDialog(String alasan) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.block, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('NOTIFIKASI SKORSING', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pemberitahuan dari Admin Dashboard:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              alasan,
              style: const TextStyle(color: Colors.black87),
            ),
            const SizedBox(height: 12),
            const Text(
              'Harap segera menghubungi Bagian Operasional PT Tiara Perkasa Mobil untuk melengkapi foto Odometer KM.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _endShift() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ringkasan Akhir Shift'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Armada Bus: ${widget.idBus}'),
            Text('Shift Kerja: ${widget.shift}'),
            Text('Supir: ${widget.idSupir}'),
            const Divider(),
            Text('Total Penumpang Masuk: $_totalMasuk'),
            Text('Total Penumpang Keluar: $_totalKeluar'),
            Text('Tarif per Orang: Rp 2.000'),
            const Divider(),
            Text(
              'Total Pendapatan: ${_currencyFormat.format(_totalPendapatan)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
            ),
            const SizedBox(height: 6),
            Text(
              'Sisa di Dalam Bus: $_penumpangDiDalam Orang',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueAccent),
            ),
            const SizedBox(height: 12),
            const Text('Apakah Anda yakin ingin mengakhiri shift dan keluar?'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              // Hentikan background GPS tracking saat shift berakhir
              _backgroundGpsStream?.cancel();
              LocationService.stopTracking();

              final dialogContext = context;
              Navigator.of(dialogContext).pop();
              // Tutup sesi shift saat ini agar shift berikutnya mulai dari 0
              await StorageService.endSession(widget.idBus, widget.shift);
              if (!mounted) return;
              Navigator.of(this.context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            child: const Text('Ya, Akhiri / Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Operasional'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          // Tombol GPS Tracking (Anggota 1)
          IconButton(
            icon: const Icon(Icons.gps_fixed),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const GpsTrackingPage()),
              );
            },
            tooltip: 'GPS Tracking',
          ),
          // Tombol Pelaporan & Kamera (KM Awal/Akhir & Trouble)
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ReportsPage(
                    idBus: widget.idBus,
                    idSupir: widget.idSupir,
                    shift: widget.shift,
                  ),
                ),
              );
            },
            tooltip: 'Pelaporan & Kamera',
          ),
          // Indikator Sinyal / Status
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Center(
              child: Row(
                children: [
                  Icon(
                    _isOnline ? Icons.signal_cellular_alt : Icons.signal_cellular_connected_no_internet_4_bar,
                    color: _isOnline ? Colors.greenAccent : Colors.orangeAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isOnline ? 'Online' : 'Offline',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HistoryPage(idBus: widget.idBus, shift: widget.shift)),
              );
            },
            tooltip: 'Histori Lokal',
          ),
        ],
      ),
      body: Column(
        children: [
          // Bar Atas Info Supir & Penugasan Kendaraan/Shift
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.blue.shade50,
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Supir: ${widget.idSupir}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      'Masuk: $_totalMasuk | Keluar: $_totalKeluar',
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.directions_bus, size: 16, color: Colors.blueAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Armada: ${widget.idBus}',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blueAccent, fontSize: 14),
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.access_time, size: 16, color: Colors.blueAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Shift Kerja: Shift ${widget.shift}',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blueAccent, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Banner Pengingat KM Awal saat baru login (Batas 1 Jam)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.amber.shade100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.speed, color: Colors.amber, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Wajib Laporkan KM Awal (Durasi 1 Jam)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ReportsPage(
                          idBus: widget.idBus,
                          idSupir: widget.idSupir,
                          shift: widget.shift,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  child: const Text('Isi KM', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

          // Kartu Informasi Utama: Jumlah Penumpang & Pendapatan
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Card Penumpang di Dalam Bus
                    Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      color: Colors.blue.shade900,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'PENUMPANG DI DALAM BUS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '$_penumpangDiDalam',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 70,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text(
                              'Orang',
                              style: TextStyle(color: Colors.white60, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Card Pendapatan Shift (Rp 2.000 per keluar)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      color: Colors.green.shade800,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.payments, color: Colors.white, size: 32),
                                SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PENDAPATAN SHIFT',
                                      style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Tarif: Rp 2.000 / orang',
                                      style: TextStyle(color: Colors.white60, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              _currencyFormat.format(_totalPendapatan),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Dua Tombol Besar: + PENUMPANG MASUK (Hijau) & - PENUMPANG KELUAR (Merah)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 70,
                    child: ElevatedButton.icon(
                      onPressed: () => _recordAction('MASUK'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle, size: 32),
                      label: const Text(
                        '+ MASUK',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SizedBox(
                    height: 70,
                    child: ElevatedButton.icon(
                      onPressed: () => _recordAction('KELUAR'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.remove_circle, size: 32),
                      label: const Text(
                        '- KELUAR',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tombol Akhiri Shift di bagian bawah
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _endShift,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.exit_to_app),
                label: const Text(
                  'AKHIRI SHIFT / KELUAR',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
