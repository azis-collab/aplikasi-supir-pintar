class TransactionModel {
  final String idTransaksi;
  final String idBus;
  final String idSupir;
  final int shift;
  final String jenisAksi; // "MASUK" atau "KELUAR"
  final double lat;
  final double lng;
  final String waktu;
  bool isSynced;

  TransactionModel({
    required this.idTransaksi,
    required this.idBus,
    required this.idSupir,
    required this.shift,
    required this.jenisAksi,
    required this.lat,
    required this.lng,
    required this.waktu,
    this.isSynced = false,
  });

  Map<String, dynamic> toJson() {
    return {
      "id_transaksi": idTransaksi,
      "id_bus": idBus,
      "id_supir": idSupir,
      "shift": shift,
      "jenis_aksi": jenisAksi,
      "latitude": lat,
      "longitude": lng,
      "waktu": waktu,
      "is_synced": isSynced,
    };
  }

  factory TransactionModel.fromJson(Map<dynamic, dynamic> json) {
    return TransactionModel(
      idTransaksi: json["id_transaksi"] ?? '',
      idBus: json["id_bus"] ?? '',
      idSupir: json["id_supir"] ?? '',
      shift: json["shift"] ?? 1,
      jenisAksi: json["jenis_aksi"] ?? 'MASUK',
      lat: (json["latitude"] ?? json["lat"] ?? 0.0).toDouble(),
      lng: (json["longitude"] ?? json["lng"] ?? 0.0).toDouble(),
      waktu: json["waktu"] ?? '',
      isSynced: json["is_synced"] ?? false,
    );
  }
}
