import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // URL Server API Anggota 3
  static const String baseUrl = 'http://192.168.1.15:8000/api/v1/transaksi/log-penumpang';

  static Future<bool> kirimDataPenumpang(Map<String, dynamic> dataTransaksi) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(dataTransaksi),
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("API Success: ${response.body}");
        return true;
      } else {
        print("API Failed with status: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("API Connection Error (Offline/Timeout): $e");
      return false;
    }
  }
}
