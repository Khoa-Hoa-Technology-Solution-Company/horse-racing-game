import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/auth_service.dart';
import '../services/sound_service.dart';
import '../services/race_engine.dart';

class GameBloc extends ChangeNotifier {
  final AuthService _auth = AuthService();
  final SoundService _sound = SoundService();

  GameState _state = GameState();
  UserModel? _currentUser;
  bool _isLoading = true;
  bool _isLoggedIn = false;

  GameState get state => _state;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;

  GameBloc() {
    _init();
  }

  Future<void> _init() async {
    await _sound.init();
    final user = await _auth.getCurrentUser();
    if (user != null) {
      _currentUser = UserModel.fromMap(user);
      _isLoggedIn = true;
      _state = GameState(
        balance: _currentUser!.balance,
        raceNumber: _currentUser!.raceCount,
        phase: GamePhase.home,
      );
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    notifyListeners();

    final result = await _auth.login(username, password);
    _isLoading = false;

    if (result != null) {
      _currentUser = UserModel.fromMap(result);
      _isLoggedIn = true;
      _state = GameState(
        balance: _currentUser!.balance,
        raceNumber: _currentUser!.raceCount,
        phase: GamePhase.home,
      );
      _sound.playCoin();
      notifyListeners();
      return true;
    }
    notifyListeners();
    return false;
  }

  Future<String?> register(String username, String password, String displayName) async {
    _isLoading = true;
    notifyListeners();

    final result = await _auth.register(username, password, displayName);
    _isLoading = false;

    if (result != null && !result.containsKey('error')) {
      _currentUser = UserModel.fromMap(result);
      _isLoggedIn = true;
      _state = GameState(
        balance: _currentUser!.balance,
        raceNumber: 1,
        phase: GamePhase.home,
      );
      _sound.playWin();
      notifyListeners();
      return null;
    }
    notifyListeners();
    return result?['error'] ?? 'Đăng ký thất bại!';
  }

  Future<void> logout() async {
    await _auth.logout();
    _currentUser = null;
    _isLoggedIn = false;
    _state = GameState();
    notifyListeners();
  }

  void goToBetting() {
    if (_state.balance <= 0) {
      _state = _state.copyWith(
        phase: GamePhase.home,
        balance: 1000,
        raceNumber: 1,
      );
      _saveToAuth();
      notifyListeners();
      return;
    }

    final horses = Horse.generateRaceHorses(DateTime.now().millisecondsSinceEpoch);
    _state = _state.copyWith(
      phase: GamePhase.betting,
      horses: horses,
      bets: [],
      winnerNumber: null,
      winAmount: 0,
      hasWon: false,
    );
    notifyListeners();
  }

  void addBet(Horse horse, int stake) {
    if (stake <= 0 || stake > _state.balance) return;

    final existingIndex = _state.bets.indexWhere((b) => b.horse.number == horse.number);

    List<Bet> newBets;
    if (existingIndex >= 0) {
      final oldStake = _state.bets[existingIndex].stake;
      newBets = List.from(_state.bets);
      newBets[existingIndex] = Bet(horse: horse, stake: stake);
      _state = _state.copyWith(
        balance: _state.balance + oldStake,
        bets: newBets,
        phase: _state.phase,
      );
      _state = _state.copyWith(balance: _state.balance - stake);
    } else {
      newBets = [..._state.bets, Bet(horse: horse, stake: stake)];
      _state = _state.copyWith(
        balance: _state.balance - stake,
        bets: newBets,
        phase: _state.phase,
      );
    }
    _sound.playBet();
    notifyListeners();
  }

  void removeBet(int horseNumber) {
    final idx = _state.bets.indexWhere((b) => b.horse.number == horseNumber);
    if (idx < 0) return;

    final removedStake = _state.bets[idx].stake;
    final newBets = List<Bet>.from(_state.bets)..removeAt(idx);
    _state = _state.copyWith(
      balance: _state.balance + removedStake,
      bets: newBets,
      phase: _state.phase,
    );
    _sound.playClick();
    notifyListeners();
  }

  Future<void> startRace() async {
    if (_state.bets.isEmpty) return;

    _state = _state.copyWith(phase: GamePhase.racing);
    notifyListeners();

    final result = RaceSimulator.simulateRace(
      _state.horses,
      DateTime.now().millisecondsSinceEpoch,
    );

    await Future.delayed(const Duration(milliseconds: 100));

    int winAmount = 0;
    bool hasWon = false;

    for (final bet in _state.bets) {
      if (bet.horse.number == result.winnerNumber) {
        winAmount += bet.potentialWin.toInt();
        hasWon = true;
      }
    }

    final record = RaceRecord(
      raceNumber: _state.raceNumber,
      finishOrder: result.finishOrder,
      winningHorse: result.winnerNumber,
      totalStake: _state.totalStake,
      winAmount: winAmount,
      hasWon: hasWon,
      playedAt: DateTime.now(),
    );

    _state = _state.copyWith(
      phase: GamePhase.result,
      winnerNumber: result.winnerNumber,
      winAmount: winAmount,
      hasWon: hasWon,
      balance: _state.balance + winAmount,
      raceNumber: _state.raceNumber + 1,
      history: [..._state.history, record],
    );

    await _saveToAuth();
    notifyListeners();
  }

  void skipRace() {
    if (_state.phase != GamePhase.racing) return;

    final winner = _state.horses[DateTime.now().millisecond % _state.horses.length].number;
    final record = RaceRecord(
      raceNumber: _state.raceNumber,
      finishOrder: _state.horses.map((h) => h.number).toList(),
      winningHorse: winner,
      totalStake: 0,
      winAmount: 0,
      hasWon: false,
      playedAt: DateTime.now(),
    );
    _state = _state.copyWith(
      phase: GamePhase.result,
      winnerNumber: winner,
      winAmount: 0,
      hasWon: false,
      raceNumber: _state.raceNumber + 1,
      history: [..._state.history, record],
    );
    notifyListeners();
  }

  void goHome() {
    _state = _state.copyWith(phase: GamePhase.home);
    notifyListeners();
  }

  Future<void> resetGame() async {
    if (_currentUser != null) {
      await _auth.resetBalance(_currentUser!.username);
      _currentUser = UserModel(
        username: _currentUser!.username,
        displayName: _currentUser!.displayName,
        balance: 1000,
        raceCount: 1,
        createdAt: _currentUser!.createdAt,
      );
    }
    _state = GameState(
      balance: 1000,
      raceNumber: 1,
      phase: GamePhase.home,
    );
    notifyListeners();
  }

  Future<void> _saveToAuth() async {
    if (_currentUser == null) return;
    await _auth.updateBalance(_currentUser!.username, _state.balance);
    await _auth.updateRaceCount(_currentUser!.username, _state.raceNumber);
    _currentUser = UserModel(
      username: _currentUser!.username,
      displayName: _currentUser!.displayName,
      balance: _state.balance,
      raceCount: _state.raceNumber,
      createdAt: _currentUser!.createdAt,
    );
  }

  void playCountdown() => _sound.playCountdown();
  void playRaceStart() => _sound.playRaceStart();
  void playWin() => _sound.playWin();
  void playLose() => _sound.playLose();
  void playHoofbeat() => _sound.playHoofbeat();
  void playClick() => _sound.playClick();
  void playCoin() => _sound.playCoin();
}

class UserModel {
  final String username;
  final String displayName;
  final int balance;
  final int raceCount;
  final String createdAt;

  UserModel({
    required this.username,
    required this.displayName,
    required this.balance,
    required this.raceCount,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      username: map['username'] ?? '',
      displayName: map['displayName'] ?? map['username'] ?? '',
      balance: (map['balance'] ?? 1000) as int,
      raceCount: (map['raceCount'] ?? 1) as int,
      createdAt: map['createdAt'] ?? DateTime.now().toIso8601String(),
    );
  }
}
