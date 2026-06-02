import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _balanceKey = 'wallet_balance';
  static const String _raceCountKey = 'race_count';

  Future<int> loadBalance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_balanceKey) ?? 1000;
  }

  Future<void> saveBalance(int balance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_balanceKey, balance);
  }

  Future<int> loadRaceCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_raceCountKey) ?? 1;
  }

  Future<void> saveRaceCount(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_raceCountKey, count);
  }

  Future<void> resetGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_balanceKey, 1000);
    await prefs.setInt(_raceCountKey, 1);
  }
}
