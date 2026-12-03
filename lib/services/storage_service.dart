import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction_model.dart';

class StorageService {
  static const String boxName = 'transactions_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox(boxName);
    }
  }

  static Box get box => Hive.box(boxName);

  static Future<void> saveTransaction(TransactionModel transaction) async {
    final b = box;
    await b.put(transaction.idTransaksi, transaction.toJson());
  }

  static List<TransactionModel> getAllTransactions() {
    final b = box;
    final List<TransactionModel> transactions = [];
    for (var key in b.keys) {
      // Skip session metadata keys
      if (key.toString().startsWith('session_')) continue;

      final data = b.get(key);
      if (data != null) {
        final Map<String, dynamic> mappedData = Map<String, dynamic>.from(data);
        transactions.add(TransactionModel.fromJson(mappedData));
      }
    }
    // Sort descending by time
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
