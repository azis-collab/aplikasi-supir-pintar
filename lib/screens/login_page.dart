import 'package:material_ui/material_ui.dart';
import 'counter_page.dart';
import '../services/storage_service.dart';
import '../services/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _supirController = TextEditingController(text: 'SUPIR-01');
  final TextEditingController _passwordController = TextEditingController(text: '123456');
  
  bool _obscurePassword = true;
  bool _isLoading = false;

  void _startOperational() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      String idSupir = _supirController.text.trim();
      String password = _passwordController.text.trim();

      // Coba ambil data shift dan armada bus yang sudah dibuat admin di dashboard (Anggota 3 & 4)
      final loginResult = await ApiService.loginSupir(idSupir, password);

      String assignedBus = 'BUS-TAYO-01';
      int assignedShift = 1;

      if (loginResult != null) {
        assignedBus = loginResult['id_bus'] ?? loginResult['bus'] ?? 'BUS-TAYO-01';
        assignedShift = loginResult['shift'] ?? loginResult['shift_id'] ?? 1;
      }

      // Inisialisasi sesi baru untuk bus & shift ini (Reset counter ke 0)
      await StorageService.startNewSession(assignedBus, assignedShift);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => CounterPage(
            idSupir: idSupir,
            idBus: assignedBus,
            shift: assignedShift,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login Akun Supir Pintar'),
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

                  // Password Input
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Masukkan password akun',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 40),

                  // Tombol Mulai Operasional (Besar & Mudah Ditekan)
                  SizedBox(
                    height: 56,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton.icon(
                            onPressed: _startOperational,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.login, size: 28),
                            label: const Text(
                              'LOGIN & MULAI OPERASIONAL',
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
