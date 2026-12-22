import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction_model.dart';
import '../models/passenger_trip_model.dart';

class StorageService {
  static const String boxName = 'transactions_box';
  static const String tripsBoxName = 'trips_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox(boxName);
    }
    if (!Hive.isBoxOpen(tripsBoxName)) {
      await Hive.openBox(tripsBoxName);
    }
  }

  static Box get box => Hive.box(boxName);
  static Box get tripsBox => Hive.box(tripsBoxName);

  static Future<void> saveTransaction(TransactionModel transaction) async {
    final b = box;
    await b.put(transaction.idTransaksi, transaction.toJson());
  }

  static List<TransactionModel> getAllTransactions() {
    final b = box;
    final List<TransactionModel> transactions = [];
    for (var key in b.keys) {
      if (key.toString().startsWith('session_')) continue;
      final data = b.get(key);
      if (data != null) {
        final Map<String, dynamic> mappedData = Map<String, dynamic>.from(data);
        transactions.add(TransactionModel.fromJson(mappedData));
      }
    }
    transactions.sort((a, b) => b.waktu.compareTo(a.waktu));
    return transactions;
  }

  static Future<void> updateSyncStatus(String idTransaksi, bool isSynced) async {
    final b = box;
    final data = b.get(idTransaksi);
    if (data != null) {
      final Map<String, dynamic> mappedData = Map<String, dynamic>.from(data);
      mappedData['is_synced'] = isSynced;
      await b.put(idTransaksi, mappedData);
    }
  }

  // --- TRIPS INDIVIDUAL PENUMPANG ---
  static Future<void> saveTrip(PassengerTripModel trip) async {
    final b = tripsBox;
    await b.put(trip.idTrip, trip.toJson());
  }

  static List<PassengerTripModel> getAllTrips() {
    final b = tripsBox;
    final List<PassengerTripModel> trips = [];
    for (var key in b.keys) {
      final data = b.get(key);
      if (data != null) {
        final Map<String, dynamic> mappedData = Map<String, dynamic>.from(data);
        trips.add(PassengerTripModel.fromJson(mappedData));
      }
    }
    trips.sort((a, b) => b.waktuMasuk.compareTo(a.waktuMasuk));
    return trips;
  }

  static List<PassengerTripModel> getActiveTrips(String idBus, int shift) {
    return getAllTrips()
        .where((t) => t.idBus == idBus && t.shift == shift && t.status == 'DI_DALAM_BUS')
        .toList();
  }

  static List<PassengerTripModel> getCompletedTrips() {
    return getAllTrips().where((t) => t.status == 'SUDAH_TURUN').toList();
  }

  static Future<void> updateTripSyncStatus(String idTrip, bool isSynced) async {
    final b = tripsBox;
    final data = b.get(idTrip);
    if (data != null) {
      final Map<String, dynamic> mappedData = Map<String, dynamic>.from(data);
      mappedData['is_synced'] = isSynced;
      await b.put(idTrip, mappedData);
    }
  }

  // Session management for per-shift clean state (Reset to 0 on new shift)
  static Future<void> startNewSession(String idBus, int shift) async {
    final b = box;
    String sessionKey = 'session_${idBus}_$shift';
    await b.put(sessionKey, DateTime.now().toIso8601String());
  }

  static String? getSessionStartTime(String idBus, int shift) {
    final b = box;
    String sessionKey = 'session_${idBus}_$shift';
    return b.get(sessionKey);
  }

  static Future<void> endSession(String idBus, int shift) async {
    final b = box;
    String sessionKey = 'session_${idBus}_$shift';
    await b.delete(sessionKey);
  }
}
