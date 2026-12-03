import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../services/storage_service.dart';
import '../services/api_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<TransactionModel> _transactions = [];
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _transactions = StorageService.getAllTransactions();
    });
  }

  Future<void> _syncPendingData() async {
    setState(() {
      _isSyncing = true;
    });

    final pendingTransactions = _transactions.where((tx) => !tx.isSynced).toList();
    if (pendingTransactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua data sudah tersinkronisasi.'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        _isSyncing = false;
      });
      return;
    }

    int successCount = 0;
    for (var tx in pendingTransactions) {
      bool success = await ApiService.kirimDataPenumpang(tx.toJson());
      if (success) {
        await StorageService.updateSyncStatus(tx.idTransaksi, true);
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
        content: Text('Sinkronisasi selesai: $successCount data berhasil dikirim ulang.'),
        backgroundColor: successCount > 0 ? Colors.green : Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _transactions.where((tx) => !tx.isSynced).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histori Transaksi Lokal'),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cloud_off, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text(
                        'Ada $pendingCount data tertunda (Offline)',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: _isSyncing ? null : _syncPendingData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                    icon: _isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.sync, size: 16),
                    label: Text(_isSyncing ? 'Mengirim...' : 'Kirim Ulang'),
                  ),
                ],
              ),
            ),

          // Daftar Histori
          Expanded(
            child: _transactions.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada riwayat transaksi.',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: _transactions.length,
                    padding: const EdgeInsets.all(12),
                    itemBuilder: (context, index) {
                      final tx = _transactions[index];
                      final isMasuk = tx.jenisAksi == 'MASUK';
                      return Card(
                        elevation: 3,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isMasuk ? Colors.green.shade100 : Colors.red.shade100,
                            child: Icon(
                              isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isMasuk ? Colors.green : Colors.red,
                            ),
                          ),
                          title: Text(
                            '${tx.jenisAksi} - ID: ${tx.idTransaksi}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text('Waktu: ${tx.waktu}'),
                              Text('GPS: (${tx.lat.toStringAsFixed(4)}, ${tx.lng.toStringAsFixed(4)})'),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    tx.isSynced ? Icons.cloud_done : Icons.cloud_off,
                                    size: 16,
                                    color: tx.isSynced ? Colors.green : Colors.orange,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    tx.isSynced ? 'Berhasil Terkirim' : 'Tersimpan Lokal/Offline',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: tx.isSynced ? Colors.green : Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          isThreeLine: true,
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
