import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'history_page.dart';
import 'login_page.dart';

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

  int get _penumpangDiDalam => (_totalMasuk - _totalKeluar) < 0 ? 0 : (_totalMasuk - _totalKeluar);

  @override
  void initState() {
    super.initState();
    _restoreCountsFromHistory();
  }

  void _restoreCountsFromHistory() {
    final sessionStart = StorageService.getSessionStartTime(widget.idBus, widget.shift);
    final transactions = StorageService.getAllTransactions();
    int masuk = 0;
    int keluar = 0;
    for (var tx in transactions) {
      if (tx.idBus == widget.idBus && tx.shift == widget.shift) {
        if (sessionStart == null || tx.waktu.compareTo(sessionStart) >= 0) {
          if (tx.jenisAksi == 'MASUK') {
            masuk++;
          } else if (tx.jenisAksi == 'KELUAR') {
            keluar++;
          }
        }
      }
    }
    setState(() {
      _totalMasuk = masuk;
      _totalKeluar = keluar;
    });
  }

  Future<void> _recordAction(String jenisAksi) async {
    // 1. Ambil koordinat GPS secara cepat
    final position = await LocationService.getCurrentLocation();

    if (!mounted) return;

    // 2. Buat ID transaksi unik & waktu
    final String idTransaksi = 'TX${DateTime.now().millisecondsSinceEpoch}';
    final String waktuStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

    // 3. Buat model transaksi
    final transaction = TransactionModel(
      idTransaksi: idTransaksi,
      idBus: widget.idBus,
      idSupir: widget.idSupir,
      shift: widget.shift,
      jenisAksi: jenisAksi,
      lat: position.latitude,
      lng: position.longitude,
      waktu: waktuStr,
      isSynced: false,
    );

    // 4. Simpan ke Database Lokal secara instan (Offline First)
    await StorageService.saveTransaction(transaction);

    if (!mounted) return;

    // 5. Update UI Counter secara instan (0 delay untuk supir)
    setState(() {
      if (jenisAksi == 'MASUK') {
        _totalMasuk++;
      } else {
        _totalKeluar++;
      }
    });

    if (!mounted) return;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text('Data $jenisAksi tersimpan lokal. Menyinkronkan...'),
        backgroundColor: Colors.blue,
        duration: const Duration(milliseconds: 800),
      ),
    );

    // 6. Kirim ke Server via API di background (non-blocking)
    ApiService.kirimDataPenumpang(transaction.toJson()).then((success) async {
      if (success) {
        await StorageService.updateSyncStatus(idTransaksi, true);
        if (mounted) {
          setState(() {
            _isOnline = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data berhasil disinkronkan ke server!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 1),
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _isOnline = false;
          });
        }
      }
    });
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
            const Divider(),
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
              Navigator.pop(context);
              // Tutup sesi shift saat ini agar shift berikutnya mulai dari 0
              await StorageService.endSession(widget.idBus, widget.shift);
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            child: const Text('Ya, Akhiri & Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.idBus} (Shift ${widget.shift})'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          // Tombol Notifikasi Teguran / Klarifikasi (Integrasi Anggota 4)
          IconButton(
            icon: const Icon(Icons.notifications_active, color: Colors.amberAccent),
            onPressed: _showTeguranKlarifikasiDialog,
            tooltip: 'Teguran & Klarifikasi Admin',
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
                MaterialPageRoute(builder: (context) => const HistoryPage()),
              );
            },
            tooltip: 'Histori Lokal',
          ),
        ],
      ),
      body: Column(
        children: [
          // Bar Atas Info Supir
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.blue.shade50,
            width: double.infinity,
            child: Row(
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
          ),

          // Kartu Informasi Utama: Jumlah Penumpang Di Dalam Bus
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  color: Colors.blue.shade900,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'PENUMPANG DI DALAM BUS',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          '$_penumpangDiDalam',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 80,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Orang',
                          style: TextStyle(color: Colors.white60, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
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
