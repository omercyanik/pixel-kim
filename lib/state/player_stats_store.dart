import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RivalryRecord {
  final String player1;
  final String player2;
  final int p1Wins;
  final int p2Wins;

  const RivalryRecord({
    required this.player1,
    required this.player2,
    required this.p1Wins,
    required this.p2Wins,
  });

  Map<String, dynamic> toJson() => {
        'p1': player1,
        'p2': player2,
        'w1': p1Wins,
        'w2': p2Wins,
      };

  factory RivalryRecord.fromJson(Map<String, dynamic> json) => RivalryRecord(
        player1: json['p1'] as String? ?? 'OYUNCU 1',
        player2: json['p2'] as String? ?? 'OYUNCU 2',
        p1Wins: (json['w1'] as num?)?.toInt() ?? 0,
        p2Wins: (json['w2'] as num?)?.toInt() ?? 0,
      );
}

/// Persistent player progression, coins, play-to-unlock sets, daily streak,
/// and 2-player rivalry scoreboard backed by SharedPreferences.
class PlayerStatsStore extends ChangeNotifier {
  static const _kStatsKey = 'piksel_player_stats_v1';
  static const int setUnlockCost = 150;

  int _coins = 60; // Starter bonus coins
  int _totalGames = 0;
  int _totalWins = 0;
  int _fastestWinQuestions = 0;
  int _dailyStreak = 0;
  int _bestDailyStreak = 0;
  String? _lastDailyDateKey;
  bool _lastDailyWon = false;
  int _lastDailyGuesses = 0;
  final Set<String> _unlockedSetIds = {};
  final Map<String, RivalryRecord> _rivalries = {};
  final Map<String, int> _characterPickCounts = {};

  int get coins => _coins;
  int get totalGames => _totalGames;
  int get totalWins => _totalWins;
  int get fastestWinQuestions => _fastestWinQuestions;
  int get dailyStreak => _dailyStreak;
  int get bestDailyStreak => _bestDailyStreak;
  String? get lastDailyDateKey => _lastDailyDateKey;
  bool get lastDailyWon => _lastDailyWon;
  int get lastDailyGuesses => _lastDailyGuesses;
  Set<String> get unlockedSetIds => Set.unmodifiable(_unlockedSetIds);
  List<RivalryRecord> get rivalries => _rivalries.values.toList();

  String? get favoriteCharacterId {
    if (_characterPickCounts.isEmpty) return null;
    final sorted = _characterPickCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  bool isSetUnlockedWithCoins(String setId) => _unlockedSetIds.contains(setId);

  bool hasPlayedDailyToday(DateTime now) =>
      _lastDailyDateKey == _dateKey(now);

  static String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStatsKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _coins = (map['coins'] as num?)?.toInt() ?? 60;
      _totalGames = (map['totalGames'] as num?)?.toInt() ?? 0;
      _totalWins = (map['totalWins'] as num?)?.toInt() ?? 0;
      _fastestWinQuestions = (map['fastestWin'] as num?)?.toInt() ?? 0;
      _dailyStreak = (map['dailyStreak'] as num?)?.toInt() ?? 0;
      _bestDailyStreak = (map['bestDailyStreak'] as num?)?.toInt() ?? 0;
      _lastDailyDateKey = map['lastDailyDate'] as String?;
      _lastDailyWon = map['lastDailyWon'] as bool? ?? false;
      _lastDailyGuesses = (map['lastDailyGuesses'] as num?)?.toInt() ?? 0;

      _unlockedSetIds
        ..clear()
        ..addAll(((map['unlockedSets'] as List?) ?? const []).cast<String>());

      _rivalries.clear();
      final rawRiv = map['rivalries'];
      if (rawRiv is Map) {
        for (final entry in rawRiv.entries) {
          if (entry.value is Map) {
            _rivalries[entry.key.toString()] = RivalryRecord.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            );
          }
        }
      }

      _characterPickCounts.clear();
      final rawPicks = map['picks'];
      if (rawPicks is Map) {
        for (final entry in rawPicks.entries) {
          _characterPickCounts[entry.key.toString()] =
              (entry.value as num?)?.toInt() ?? 0;
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'coins': _coins,
        'totalGames': _totalGames,
        'totalWins': _totalWins,
        'fastestWin': _fastestWinQuestions,
        'dailyStreak': _dailyStreak,
        'bestDailyStreak': _bestDailyStreak,
        'lastDailyDate': _lastDailyDateKey,
        'lastDailyWon': _lastDailyWon,
        'lastDailyGuesses': _lastDailyGuesses,
        'unlockedSets': _unlockedSetIds.toList(),
        'rivalries': _rivalries.map((k, v) => MapEntry(k, v.toJson())),
        'picks': _characterPickCounts,
      };
      await prefs.setString(_kStatsKey, jsonEncode(data));
    } catch (_) {}
  }

  void recordCharacterPicked(String characterId) {
    _characterPickCounts[characterId] =
        (_characterPickCounts[characterId] ?? 0) + 1;
    _save();
  }

  void recordDailyResult({
    required DateTime date,
    required bool won,
    required int questionsUsed,
  }) {
    final key = _dateKey(date);
    if (_lastDailyDateKey == key) return;

    final yesterdayKey = _dateKey(date.subtract(const Duration(days: 1)));
    if (won) {
      _dailyStreak =
          (_lastDailyDateKey == yesterdayKey && _lastDailyWon) ? _dailyStreak + 1 : 1;
      if (_dailyStreak > _bestDailyStreak) {
        _bestDailyStreak = _dailyStreak;
      }
      _coins += 50;
      _totalWins++;
      if (_fastestWinQuestions == 0 || questionsUsed < _fastestWinQuestions) {
        _fastestWinQuestions = questionsUsed;
      }
    } else {
      _dailyStreak = 0;
    }

    _totalGames++;
    _lastDailyDateKey = key;
    _lastDailyWon = won;
    _lastDailyGuesses = questionsUsed;
    _save();
    notifyListeners();
  }

  void recordSoloBotResult({
    required bool playerWon,
    required int questionsUsed,
    required int rewardCoins,
  }) {
    _totalGames++;
    if (playerWon) {
      _totalWins++;
      _coins += rewardCoins;
      if (questionsUsed > 0 &&
          (_fastestWinQuestions == 0 || questionsUsed < _fastestWinQuestions)) {
        _fastestWinQuestions = questionsUsed;
      }
    } else {
      _coins += 5; // Participation bonus
    }
    _save();
    notifyListeners();
  }

  void recordTwoPlayerRound({
    required String player1,
    required String player2,
    required int winnerNum,
  }) {
    _totalGames++;
    _coins += 15;

    final p1 = player1.trim().toUpperCase();
    final p2 = player2.trim().toUpperCase();
    final pair = [p1, p2]..sort();
    final key = '${pair[0]}::${pair[1]}';
    final existing = _rivalries[key] ??
        RivalryRecord(player1: pair[0], player2: pair[1], p1Wins: 0, p2Wins: 0);

    final winnerName = winnerNum == 1 ? p1 : p2;
    _rivalries[key] = RivalryRecord(
      player1: existing.player1,
      player2: existing.player2,
      p1Wins: existing.p1Wins + (winnerName == existing.player1 ? 1 : 0),
      p2Wins: existing.p2Wins + (winnerName == existing.player2 ? 1 : 0),
    );
    _save();
    notifyListeners();
  }

  bool unlockSetWithCoins(String setId) {
    if (_unlockedSetIds.contains(setId)) return true;
    if (_coins < setUnlockCost) return false;
    _coins -= setUnlockCost;
    _unlockedSetIds.add(setId);
    _save();
    notifyListeners();
    return true;
  }
}
