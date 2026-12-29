import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/character.dart';
import '../services/trait_evaluator.dart';

enum GamePhase {
  handoffToPickP1,
  pickSecretP1,
  handoffToPickP2,
  pickSecretP2,
  handoffToTurn,
  playing,
  roundOver,
}

enum GameMode {
  classic, // Sınırsız süre & soru
  blitz15, // 15 saniye geri sayım
  fiveQuestions, // Oyuncu başına max 5 soru
  bluff, // Her oyuncunun 1 yalan (blöf) hakkı!
}

class GameController extends ChangeNotifier {
  final CharacterSet characterSet;
  final String player1Name;
  final String player2Name;
  final int bestOfRounds;
  final GameMode gameMode;
  final Random _random;

  GamePhase _phase = GamePhase.pickSecretP1;
  int _currentPlayer = 1; // 1 or 2
  int _roundNumber = 1;
  int _scoreP1 = 0;
  int _scoreP2 = 0;

  Character? _secretP1;
  Character? _secretP2;
  Character? _pendingPick;

  final Set<String> _eliminatedP1 = {};
  final Set<String> _eliminatedP2 = {};

  late List<Character> _boardOrderP1;
  late List<Character> _boardOrderP2;

  // Turn counters (used for 5-question mode)
  int _turnsUsedP1 = 0;
  int _turnsUsedP2 = 0;

  // Jokers (1 each per player per round)
  bool _xrayUsedP1 = false;
  bool _xrayUsedP2 = false;
  bool _doubleTurnUsedP1 = false;
  bool _doubleTurnUsedP2 = false;
  bool _shuffleUsedP1 = false;
  bool _shuffleUsedP2 = false;
  bool _extraTurnActive = false;

  // Bluff mode state (1 lie per player per round)
  bool _bluffUsedP1 = false;
  bool _bluffUsedP2 = false;
  bool _bluffArmedThisTurn = false;
  bool _opponentBluffedLastTurn = false;

  int? _roundWinner;
  String? _roundSummary;
  String? _activeQuestionBanner;
  String? _jokerBanner;

  GameController({
    required this.characterSet,
    required String player1Name,
    required String player2Name,
    this.bestOfRounds = 3,
    this.gameMode = GameMode.classic,
    Random? random,
  })  : player1Name = player1Name.trim().isEmpty ? 'OYUNCU 1' : player1Name.trim(),
        player2Name = player2Name.trim().isEmpty ? 'OYUNCU 2' : player2Name.trim(),
        _random = random ?? Random() {
    _boardOrderP1 = List.of(characterSet.characters);
    _boardOrderP2 = List.of(characterSet.characters);
  }

  GamePhase get phase => _phase;
  int get currentPlayer => _currentPlayer;
  int get roundNumber => _roundNumber;
  int get scoreP1 => _scoreP1;
  int get scoreP2 => _scoreP2;
  Character? get secretP1 => _secretP1;
  Character? get secretP2 => _secretP2;
  Character? get pendingPick => _pendingPick;
  int? get roundWinner => _roundWinner;
  String? get roundSummary => _roundSummary;
  String? get activeQuestionBanner => _activeQuestionBanner;
  String? get jokerBanner => _jokerBanner;
  bool get extraTurnActive => _extraTurnActive;

  String get currentPlayerName => _currentPlayer == 1 ? player1Name : player2Name;
  String get opponentPlayerName => _currentPlayer == 1 ? player2Name : player1Name;

  Character? get currentPlayerSecret => _currentPlayer == 1 ? _secretP1 : _secretP2;
  Character? get opponentSecret => _currentPlayer == 1 ? _secretP2 : _secretP1;

  Set<String> get currentEliminated =>
      _currentPlayer == 1 ? _eliminatedP1 : _eliminatedP2;

  List<Character> get currentBoardOrder =>
      _currentPlayer == 1 ? _boardOrderP1 : _boardOrderP2;

  int get remainingOpenCount =>
      characterSet.characters.length - currentEliminated.length;

  int get winsNeeded => (bestOfRounds ~/ 2) + 1;
  bool get isMatchOver => _scoreP1 >= winsNeeded || _scoreP2 >= winsNeeded;

  // 5-question mode helpers
  int get currentTurnsUsed => _currentPlayer == 1 ? _turnsUsedP1 : _turnsUsedP2;
  int get questionsRemaining => (5 - currentTurnsUsed).clamp(0, 5);
  bool get mustGuessNow =>
      gameMode == GameMode.fiveQuestions && currentTurnsUsed >= 5;

  // Joker availability for active player
  bool get canUseXRay => _currentPlayer == 1 ? !_xrayUsedP1 : !_xrayUsedP2;
  bool get canUseDoubleTurn =>
      _currentPlayer == 1 ? !_doubleTurnUsedP1 : !_doubleTurnUsedP2;
  bool get canUseShuffle =>
      _currentPlayer == 1 ? !_shuffleUsedP1 : !_shuffleUsedP2;

  // Bluff mode helpers
  bool get canArmBluff =>
      gameMode == GameMode.bluff &&
      (_currentPlayer == 1 ? !_bluffUsedP1 : !_bluffUsedP2) &&
      !_bluffArmedThisTurn;
  bool get isBluffArmedThisTurn => _bluffArmedThisTurn;
  bool get canCallBluff =>
      gameMode == GameMode.bluff && (_turnsUsedP1 + _turnsUsedP2) > 0;

  void selectPendingPick(Character character) {
    _pendingPick = character;
    notifyListeners();
  }

  void pickRandomPending() {
    final chars = characterSet.characters;
    _pendingPick = chars[_random.nextInt(chars.length)];
    notifyListeners();
  }

  void confirmSecretPick() {
    if (_pendingPick == null) return;

    if (_phase == GamePhase.pickSecretP1) {
      _secretP1 = _pendingPick;
      _pendingPick = null;
      _currentPlayer = 2;
      _phase = GamePhase.handoffToPickP2;
      notifyListeners();
    } else if (_phase == GamePhase.pickSecretP2) {
      _secretP2 = _pendingPick;
      _pendingPick = null;
      _currentPlayer = 1;
      _phase = GamePhase.handoffToTurn;
      notifyListeners();
    }
  }

  void proceedFromPrivacyCurtain() {
    if (_phase == GamePhase.handoffToPickP1) {
      _phase = GamePhase.pickSecretP1;
    } else if (_phase == GamePhase.handoffToPickP2) {
      _phase = GamePhase.pickSecretP2;
    } else if (_phase == GamePhase.handoffToTurn) {
      _phase = GamePhase.playing;
    }
    notifyListeners();
  }

  void toggleEliminateCard(String characterId) {
    if (_phase != GamePhase.playing) return;
    final set = currentEliminated;
    if (set.contains(characterId)) {
      set.remove(characterId);
    } else {
      set.add(characterId);
    }
    notifyListeners();
  }

  void setActiveQuestion(String question) {
    _activeQuestionBanner = question;
    notifyListeners();
  }

  void clearActiveQuestion() {
    _activeQuestionBanner = null;
    notifyListeners();
  }

  // --- JOKERS ---

  String? useXRayJoker() {
    if (_phase != GamePhase.playing || !canUseXRay || opponentSecret == null) {
      return null;
    }
    if (_currentPlayer == 1) {
      _xrayUsedP1 = true;
    } else {
      _xrayUsedP2 = true;
    }
    final clue = TraitEvaluator.generateXRayClue(opponentSecret!, random: _random);
    _jokerBanner = '🔍 RÖNTGEN İPUCU: $clue';
    notifyListeners();
    return clue;
  }

  void useDoubleTurnJoker() {
    if (_phase != GamePhase.playing || !canUseDoubleTurn) return;
    if (_currentPlayer == 1) {
      _doubleTurnUsedP1 = true;
    } else {
      _doubleTurnUsedP2 = true;
    }
    _extraTurnActive = true;
    _jokerBanner = '⚡ ÇİFT SORU AKTİF! BU TURDAN SONRA SIRA SENDE KALACAK.';
    notifyListeners();
  }

  void useShuffleOpponentJoker() {
    if (_phase != GamePhase.playing || !canUseShuffle) return;
    if (_currentPlayer == 1) {
      _shuffleUsedP1 = true;
      _boardOrderP2.shuffle(_random);
    } else {
      _shuffleUsedP2 = true;
      _boardOrderP1.shuffle(_random);
    }
    _jokerBanner = '🌪️ RAKİBİN TAHTASI KARIŞTIRILDI!';
    notifyListeners();
  }

  // --- BLUFF MODE ---

  void armBluff() {
    if (_phase != GamePhase.playing || !canArmBluff) return;
    if (_currentPlayer == 1) {
      _bluffUsedP1 = true;
    } else {
      _bluffUsedP2 = true;
    }
    _bluffArmedThisTurn = true;
    _jokerBanner = '🃏 BLÖF AKTİF! BU TURDA 1 KEZ YALAN CEVAP VEREBİLİRSİN!';
    notifyListeners();
  }

  void callBluff() {
    if (_phase != GamePhase.playing || !canCallBluff) return;
    final opponent = _currentPlayer == 1 ? 2 : 1;
    if (_opponentBluffedLastTurn) {
      _finishRound(
        winner: _currentPlayer,
        summary: '$currentPlayerName BLÖFÜ YAKALADI! 🃏',
      );
    } else {
      _finishRound(
        winner: opponent,
        summary: '$currentPlayerName HAKSIZ BLÖF SUÇLAMASI YAPTI!',
      );
    }
  }

  void endTurn() {
    if (_phase != GamePhase.playing) return;
    if (_currentPlayer == 1) {
      _turnsUsedP1++;
    } else {
      _turnsUsedP2++;
    }

    if (_extraTurnActive) {
      _extraTurnActive = false;
      _activeQuestionBanner = null;
      _jokerBanner = '⚡ EKSTRA SORU HAKKIN BAŞLADI!';
      notifyListeners();
      return;
    }

    _opponentBluffedLastTurn = _bluffArmedThisTurn;
    _bluffArmedThisTurn = false;
    _currentPlayer = _currentPlayer == 1 ? 2 : 1;
    _activeQuestionBanner = null;
    _jokerBanner = null;
    _phase = GamePhase.handoffToTurn;
    notifyListeners();
  }

  void makeFinalGuess(Character guessedCharacter) {
    if (_phase != GamePhase.playing) return;
    final target = opponentSecret;
    if (target == null) return;

    final isCorrect = guessedCharacter.id == target.id;
    if (isCorrect) {
      _finishRound(
        winner: _currentPlayer,
        summary: '$currentPlayerName DOĞRU BİLDİ!',
      );
    } else {
      final winner = _currentPlayer == 1 ? 2 : 1;
      _finishRound(
        winner: winner,
        summary:
            '$currentPlayerName YANLIŞ TAHMİN YAPTI (${guessedCharacter.name})!',
      );
    }
  }

  void _finishRound({required int winner, required String summary}) {
    _roundWinner = winner;
    if (winner == 1) {
      _scoreP1++;
    } else {
      _scoreP2++;
    }
    _roundSummary = summary;
    _phase = GamePhase.roundOver;
    notifyListeners();
  }

  void startNextRound() {
    if (isMatchOver) {
      _scoreP1 = 0;
      _scoreP2 = 0;
      _roundNumber = 1;
    } else {
      _roundNumber++;
    }
    _secretP1 = null;
    _secretP2 = null;
    _pendingPick = null;
    _eliminatedP1.clear();
    _eliminatedP2.clear();
    _boardOrderP1 = List.of(characterSet.characters);
    _boardOrderP2 = List.of(characterSet.characters);
    _turnsUsedP1 = 0;
    _turnsUsedP2 = 0;
    _xrayUsedP1 = false;
    _xrayUsedP2 = false;
    _doubleTurnUsedP1 = false;
    _doubleTurnUsedP2 = false;
    _shuffleUsedP1 = false;
    _shuffleUsedP2 = false;
    _extraTurnActive = false;
    _bluffUsedP1 = false;
    _bluffUsedP2 = false;
    _bluffArmedThisTurn = false;
    _opponentBluffedLastTurn = false;
    _roundWinner = null;
    _roundSummary = null;
    _activeQuestionBanner = null;
    _jokerBanner = null;
    _currentPlayer = 1;
    _phase = GamePhase.handoffToPickP1;
    notifyListeners();
  }
}
