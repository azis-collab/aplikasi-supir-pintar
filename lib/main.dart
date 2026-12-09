import 'package:material_ui/material_ui.dart';
import 'services/storage_service.dart';
import 'screens/login_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi Hive Storage untuk Offline-First
  await StorageService.init();

  runApp(const TayoDriverApp());
}

class TayoDriverApp extends StatelessWidget {
  const TayoDriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Supir Tayo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}
