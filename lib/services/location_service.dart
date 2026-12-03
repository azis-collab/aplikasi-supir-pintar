import 'package:geolocator/geolocator.dart';

class LocationService {
  static Future<Position> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return _defaultPosition();
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return _defaultPosition();
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return _defaultPosition();
      }

      // Coba ambil posisi terakhir yang tersimpan agar instan
      Position? lastPosition = await Geolocator.getLastKnownPosition();
      if (lastPosition != null) {
        return lastPosition;
      }

      // Jika tidak ada, ambil posisi saat ini dengan timeout cepat (2 detik)
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      ).timeout(const Duration(seconds: 2), onTimeout: () {
        return _defaultPosition();
      });
    } catch (e) {
      return _defaultPosition();
    }
  }

  static Position _defaultPosition() {
    return Position(
      latitude: -6.175392,
      longitude: 106.827153,
      timestamp: DateTime.now(),
      accuracy: 0.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );
  }
}
