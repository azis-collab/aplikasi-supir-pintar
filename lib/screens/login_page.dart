import 'package:flutter/material.dart';
import 'counter_page.dart';
import '../services/storage_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _supirController = TextEditingController(text: 'SUPIR-01');

  final List<String> _busList = ['BUS-TAYO-01', 'BUS-TAYO-02', 'BUS-TAYO-03'];
  String _selectedBus = 'BUS-TAYO-01';

  final List<int> _shiftList = [1, 2, 3];
  int _selectedShift = 1;

  void _startOperational() async {
    if (_formKey.currentState!.validate()) {
      // Inisialisasi sesi baru untuk bus & shift ini (Reset counter ke 0)
      await StorageService.startNewSession(_selectedBus, _selectedShift);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => CounterPage(
            idSupir: _supirController.text.trim(),
            idBus: _selectedBus,
            shift: _selectedShift,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login Operasional Supir Tayo'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.directions_bus,
                    size: 80,
                    color: Colors.blueAccent,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Selamat Datang, Pak/Bu Supir!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 30),
                  
                  // ID Supir Input
                  TextFormField(
                    controller: _supirController,
                    decoration: const InputDecoration(
                      labelText: 'ID Supir',
                      hintText: 'Contoh: SUPIR-01',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'ID Supir tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Dropdown Bus
                  DropdownButtonFormField<String>(
                    value: _selectedBus,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Armada Bus',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.bus_alert),
                    ),
                    items: _busList.map((bus) {
                      return DropdownMenuItem(
                        value: bus,
                        child: Text(bus),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedBus = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  // Dropdown Shift
                  DropdownButtonFormField<int>(
                    value: _selectedShift,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Shift Kerja',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.access_time),
                    ),
                    items: _shiftList.map((shift) {
                      return DropdownMenuItem(
                        value: shift,
                        child: Text('Shift $shift'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedShift = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 40),

                  // Tombol Mulai Operasional (Besar & Mudah Ditekan)
                  SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _startOperational,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow, size: 28),
                      label: const Text(
                        'MULAI OPERASIONAL',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
