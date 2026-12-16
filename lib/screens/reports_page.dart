import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  }

  Future<void> _takePhoto(String type) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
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
        SnackBar(content: Text('Gagal membuka kamera: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _submitKmReport() {
    if (_kmAwalController.text.isEmpty && _kmAkhirController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi angka kilometer terlebih dahulu!'), backgroundColor: Colors.orange),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan Kilometer & Foto Odometer berhasil dikirim!'),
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
          // Tab 1: Pelaporan Kilometer (KM Awal & Akhir)
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Foto Odometer & Catat KM Bus',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                
                // KM Awal Card
                Card(
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('KM Awal (Awal Shift)', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _takePhoto('KM_AWAL'),
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Foto Odometer Awal'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                            ),
                            const SizedBox(width: 10),
                            if (_fotoKmAwal != null)
                              const Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.green),
                                  SizedBox(width: 4),
                                  Text('Ada', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // KM Akhir Card
                Card(
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('KM Akhir (Akhir Shift)', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _takePhoto('KM_AKHIR'),
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Foto Odometer Akhir'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                            ),
                            const SizedBox(width: 10),
                            if (_fotoKmAkhir != null)
                              const Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.green),
                                  SizedBox(width: 4),
                                  Text('Ada', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _submitKmReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: const Icon(Icons.send),
                  label: const Text('Kirim Laporan Kilometer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // Tab 2: Laporan Trouble di Jalan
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
                  onPressed: () => _takePhoto('TROUBLE'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Ambil Foto Bukti Kejadian'),
                ),

                if (_fotoTrouble != null) ...[
                  const SizedBox(height: 10),
                  const Text('Bukti Foto Terambil:', style: TextStyle(fontWeight: FontWeight.bold)),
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
