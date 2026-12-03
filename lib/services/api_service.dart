import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // URL Publik Ngrok sesuai port 9180 dan endpoint backend
  static const String baseUrl = "https://collar-decode-overtake.ngrok-free.dev/api/v1/locations";
  static const String authUrl = "https://collar-decode-overtake.ngrok-free.dev/api/v1/auth/login";

  static Future<bool> kirimDataPenumpang(Map<String, dynamic> dataTransaksi) async {
    try {
      int appShift = dataTransaksi["shift"] ?? 1;
      
      // Mapping shift aplikasi (1, 2, 3) ke ID shift yang valid di database server
      int backendShiftId = 15;
      if (appShift == 1) {
        backendShiftId = 15;
      } else if (appShift == 2) {
        backendShiftId = 16;
      } else if (appShift == 3) {
        backendShiftId = 17;
      }

      final payload = {
        "shift_id": backendShiftId,
        "latitude": dataTransaksi["latitude"] ?? dataTransaksi["lat"] ?? -6.175392,
        "longitude": dataTransaksi["longitude"] ?? dataTransaksi["lng"] ?? 106.827153,
      };

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "ngrok-skip-browser-warning": "true",
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("API Success: ${response.body}");
        return true;
      } else {
        print("API Failed with status: ${response.statusCode} - Body: ${response.body}");
        return false;
      }
    } catch (e) {
      print("API Connection Error (Offline/Timeout): $e");
      return false;
    }
  }

  // Fungsi Login untuk mengambil jadwal shift & armada bus yang dibuat Admin di Dashboard (Anggota 3 & 4)
  static Future<Map<String, dynamic>?> loginSupir(String idSupir, String password) async {
    try {
      final response = await http.post(
        Uri.parse(authUrl),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "ngrok-skip-browser-warning": "true",
        },
        body: jsonEncode({
          "id_supir": idSupir,
          "password": password,
        }),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("Login API Error (Offline Mode): $e");
      return null;
    }
  }
}
