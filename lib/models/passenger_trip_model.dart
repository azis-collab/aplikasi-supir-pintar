class PassengerTripModel {
  final String idTrip;
  final int passengerNumber;
  final String idBus;
  final String idSupir;
  final int shift;
  String status; // "DI_DALAM_BUS" atau "SUDAH_TURUN"
  final String waktuMasuk;
  final double latMasuk;
  final double lngMasuk;
  String? waktuKeluar;
  double? latKeluar;
  double? lngKeluar;
  bool isSynced;

  PassengerTripModel({
    required this.idTrip,
    required this.passengerNumber,
    required this.idBus,
    required this.idSupir,
    required this.shift,
    this.status = "DI_DALAM_BUS",
    required this.waktuMasuk,
    required this.latMasuk,
    required this.lngMasuk,
    this.waktuKeluar,
    this.latKeluar,
    this.lngKeluar,
    this.isSynced = false,
  });

  Map<String, dynamic> toJson() {
    return {
      "id_trip": idTrip,
      "passenger_number": passengerNumber,
      "id_bus": idBus,
      "id_supir": idSupir,
      "shift": shift,
      "status": status,
      "waktu_masuk": waktuMasuk,
      "lat_masuk": latMasuk,
      "lng_masuk": lngMasuk,
      "waktu_keluar": waktuKeluar,
      "lat_keluar": latKeluar,
      "lng_keluar": lngKeluar,
      "is_synced": isSynced,
    };
  }

  factory PassengerTripModel.fromJson(Map<dynamic, dynamic> json) {
    return PassengerTripModel(
      idTrip: json["id_trip"] ?? '',
      passengerNumber: json["passenger_number"] ?? 1,
      idBus: json["id_bus"] ?? '',
      idSupir: json["id_supir"] ?? '',
      shift: json["shift"] ?? 1,
      status: json["status"] ?? 'DI_DALAM_BUS',
      waktuMasuk: json["waktu_masuk"] ?? '',
      latMasuk: (json["lat_masuk"] ?? 0.0).toDouble(),
      lngMasuk: (json["lng_masuk"] ?? 0.0).toDouble(),
      waktuKeluar: json["waktu_keluar"],
      latKeluar: json["lat_keluar"] != null ? (json["lat_keluar"]).toDouble() : null,
      lngKeluar: json["lng_keluar"] != null ? (json["lng_keluar"]).toDouble() : null,
      isSynced: json["is_synced"] ?? false,
    );
  }
}
