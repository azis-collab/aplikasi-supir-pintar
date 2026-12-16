import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/storage_service.dart';

class ReportsPage extends StatefulWidget {
  final String idBus;
  final String idSupir;
  final int shift;

  const ReportsPage({
    super.key,
    required this.idBus,
    required this.idSupir,
    required this.shift,
  });

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();

  // Status Pelaporan KM (Sequential: KM Awal Dulu -> KM Akhir)
  bool _isKmAwalSubmitted = false;

  // Timer 1 Jam Pelaporan KM Awal
  late Timer _timer;
  int _secondsRemaining = 3600; // 1 Jam = 3600 detik

  // Controller KM
  final TextEditingController _kmAwalController = TextEditingController();
  File? _fotoKmAwal;

  final TextEditingController _kmAkhirController = TextEditingController();
  File? _fotoKmAkhir;

  // Controller Trouble
  final TextEditingController _troubleDescController = TextEditingController();
  String _selectedTroubleType = 'Mesin Mogok / Overheat';
  File? _fotoTrouble;
  final List<String> _troubleTypes = [
    'Mesin Mogok / Overheat',
    'Ban Bocor / Pecah',
    'Kecelakaan / Tabrakan',
    'AC / Pintu Rusak',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _startCountdownTimer();
  }

  void _updateRemainingTime() {
    final sessionStartStr = StorageService.getSessionStartTime(widget.idBus, widget.shift);
    if (sessionStartStr != null) {
      try {
        final sessionStart = DateTime.parse(sessionStartStr);
        final elapsedSeconds = DateTime.now().difference(sessionStart).inSeconds;
        int remaining = 3600 - elapsedSeconds;
        if (remaining < 0) remaining = 0;
        if (mounted) {
          setState(() {
            _secondsRemaining = remaining;
          });
        }
      } catch (e) {
        // Fallback
      }
    }
  }

  void _startCountdownTimer() {
    _updateRemainingTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      _updateRemainingTime();
      if (_secondsRemaining <= 0 || _isKmAwalSubmitted) {
        _timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatTimer(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  // Fungsi Pemilihan Sumber Foto (Kamera / Galeri HP)
  void _showImageSourcePicker(String type) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Sumber Foto Bukti',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blueAccent,
                child: Icon(Icons.camera_alt, color: Colors.white),
              ),
              title: const Text('Kamera (Ambil Foto Langsung)'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(type, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.purple,
                child: Icon(Icons.photo_library, color: Colors.white),
              ),
              title: const Text('Galeri HP (Pilih Foto dari Galeri)'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(type, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(String type, ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (image != null) {
        setState(() {
          if (type == 'KM_AWAL') {
            _fotoKmAwal = File(image.path);
          } else if (type == 'KM_AKHIR') {
            _fotoKmAkhir = File(image.path);
          } else if (type == 'TROUBLE') {
            _fotoTrouble = File(image.path);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _submitKmAwal() {
    if (_kmAwalController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi angka KM Awal terlebih dahulu!'), backgroundColor: Colors.orange),
      );
      return;
    }
    setState(() {
      _isKmAwalSubmitted = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan KM Awal berhasil disimpan! Formulir KM Akhir kini terbuka.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _submitKmAkhir() {
    if (_kmAkhirController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi angka KM Akhir terlebih dahulu!'), backgroundColor: Colors.orange),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan KM Akhir berhasil dikirim ke Admin!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _submitTroubleReport() {
    if (_fotoTrouble == null && _troubleDescController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan foto atau deskripsi kendala!'), backgroundColor: Colors.orange),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Laporan Kendala "$_selectedTroubleType" berhasil dikirim ke Admin!'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pelaporan & Kamera (${widget.idBus})'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.amberAccent,
          tabs: const [
            Tab(icon: Icon(Icons.speed), text: 'Kilometer (KM)'),
            Tab(icon: Icon(Icons.warning_amber), text: 'Kendala / Trouble'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Pelaporan Kilometer (Sequential: KM Awal -> KM Akhir)
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Phase 1: KM AWAL (Wajib diisi di awal shift dengan durasi 1 Jam)
                if (!_isKmAwalSubmitted) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.amber.shade700),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.timer, color: Colors.amber),
                            SizedBox(width: 8),
                            Text(
                              'Batas Waktu KM Awal:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Text(
                          _formatTimer(_secondsRemaining),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _secondsRemaining < 600 ? Colors.red : Colors.blue.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '1. Laporan Kilometer Awal (Start Shift)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Harap catat angka KM Awal dan sertakan foto odometer dalam 1 jam pertama.',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _kmAwalController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Angka KM Awal',
                              hintText: 'Contoh: 12500',
                              border: OutlineInputBorder(),
                              suffixText: 'KM',
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () => _showImageSourcePicker('KM_AWAL'),
                            icon: const Icon(Icons.add_a_photo),
                            label: const Text('Foto Odometer KM Awal (Kamera / Galeri)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          if (_fotoKmAwal != null) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(_fotoKmAwal!, height: 140, width: double.infinity, fit: BoxFit.cover),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _submitKmAwal,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.check),
                              label: const Text('SIMPAN & KIRIM KM AWAL', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // Phase 2: KM AKHIR (Tersedia setelah KM Awal selesai, tanpa durasi)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green.shade700),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 8),
                        Text(
                          'KM Awal Terlaporkan. Formulir KM Akhir Siap Diisi.',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '2. Laporan Kilometer Akhir (Akhir Shift)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Dapat diisi menjelang/saat shift berakhir (Tanpa batas waktu).',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _kmAkhirController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Angka KM Akhir',
                              hintText: 'Contoh: 12650',
                              border: OutlineInputBorder(),
                              suffixText: 'KM',
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () => _showImageSourcePicker('KM_AKHIR'),
                            icon: const Icon(Icons.add_a_photo),
                            label: const Text('Foto Odometer KM Akhir (Kamera / Galeri)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          if (_fotoKmAkhir != null) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(_fotoKmAkhir!, height: 140, width: double.infinity, fit: BoxFit.cover),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _submitKmAkhir,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.send),
                              label: const Text('KIRIM LAPORAN KM AKHIR', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tab 2: Laporan Trouble di Jalan (Bisa Kamera & Galeri)
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Laporan Kendala / Trouble di Jalan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _selectedTroubleType,
                  decoration: const InputDecoration(
                    labelText: 'Jenis Kendala',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.report_problem, color: Colors.red),
                  ),
                  items: _troubleTypes.map((type) {
                    return DropdownMenuItem(value: type, child: Text(type));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedTroubleType = value!;
                    });
                  },
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: _troubleDescController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Kendala & Lokasi',
                    hintText: 'Jelaskan kondisi bus atau kendala yang dialami...',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                ElevatedButton.icon(
                  onPressed: () => _showImageSourcePicker('TROUBLE'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.add_a_photo),
                  label: const Text('Upload Foto Bukti (Kamera / Galeri)'),
                ),

                if (_fotoTrouble != null) ...[
                  const SizedBox(height: 10),
                  const Text('Bukti Foto Terlampir:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(_fotoTrouble!, height: 180, width: double.infinity, fit: BoxFit.cover),
                  ),
                ],

                const SizedBox(height: 24),

                ElevatedButton.icon(
                  onPressed: _submitTroubleReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: const Icon(Icons.warning),
                  label: const Text('KIRIM LAPORAN DARURAT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
