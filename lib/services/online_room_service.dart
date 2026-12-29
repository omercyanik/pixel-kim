import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/character.dart';
import '../models/online_room.dart';
import 'supabase_config.dart';

class OnlineRoomException implements Exception {
  final String message;
  const OnlineRoomException(this.message);

  @override
  String toString() => message;
}

/// Manages 2-phone room lifecycle & Realtime sync over Supabase.
class OnlineRoomService {
  final Random _random;

  OnlineRoomService({Random? random}) : _random = random ?? Random();

  SupabaseClient get _client {
    if (!SupabaseConfig.isInitialized) {
      throw const OnlineRoomException(
        'Supabase bağlantısı yapılandırılmadı. SUPABASE_URL ve SUPABASE_ANON_KEY tanımlanmalı.',
      );
    }
    return Supabase.instance.client;
  }

  /// Generates a 4-digit room code (1000..9999).
  String generateRoomCode() => (1000 + _random.nextInt(9000)).toString();

  Future<OnlineRoom> createRoom({
    required String setId,
    required int bestOf,
    required String player1Name,
  }) async {
    final cleanName =
        player1Name.trim().isEmpty ? 'OYUNCU 1' : player1Name.trim().toUpperCase();

    for (int attempt = 0; attempt < 5; attempt++) {
      final code = generateRoomCode();
      final existing = await _client
          .from('game_rooms')
          .select('room_code')
          .eq('room_code', code)
          .maybeSingle();
      if (existing != null) continue;

      final payload = {
        'room_code': code,
        'set_id': setId,
        'best_of': bestOf,
        'phase': OnlineRoomPhase.waitingForP2.name,
        'turn': 1,
        'round_number': 1,
        'p1_name': cleanName,
        'p1_score': 0,
        'p1_ready': false,
        'p2_score': 0,
        'p2_ready': false,
        'question_history': <Map<String, dynamic>>[],
      };

      final inserted = await _client
          .from('game_rooms')
          .insert(payload)
          .select()
          .single();
      return OnlineRoom.fromJson(inserted);
    }

    throw const OnlineRoomException('Oda kodu oluşturulamadı. Tekrar dene.');
  }

  Future<OnlineRoom> joinRoom({
    required String roomCode,
    required String player2Name,
  }) async {
    final code = roomCode.trim();
    if (code.length != 4) {
      throw const OnlineRoomException('4 haneli geçerli bir oda kodu gir.');
    }

    final existing = await _client
        .from('game_rooms')
        .select()
        .eq('room_code', code)
        .maybeSingle();

    if (existing == null) {
      throw const OnlineRoomException('Bu koda ait oda bulunamadı.');
    }

    final room = OnlineRoom.fromJson(existing);
    if (room.phase != OnlineRoomPhase.waitingForP2 && room.p2Name != null) {
      throw const OnlineRoomException('Bu oda zaten dolu.');
    }

    final cleanName =
        player2Name.trim().isEmpty ? 'OYUNCU 2' : player2Name.trim().toUpperCase();

    final updated = await _client
        .from('game_rooms')
        .update({
          'p2_name': cleanName,
          'phase': OnlineRoomPhase.pickingSecrets.name,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('room_code', code)
        .select()
        .single();

    return OnlineRoom.fromJson(updated);
  }

  Stream<OnlineRoom> watchRoom(String roomCode) {
    return _client
        .from('game_rooms')
        .stream(primaryKey: ['room_code'])
        .eq('room_code', roomCode)
        .map((rows) {
          if (rows.isEmpty) {
            throw const OnlineRoomException('Oda kapatıldı.');
          }
          return OnlineRoom.fromJson(rows.first);
        });
  }

  Future<void> submitSecret({
    required OnlineRoom room,
    required int playerNum,
    required String characterId,
  }) async {
    final p1Ready = playerNum == 1 ? true : room.p1Ready;
    final p2Ready = playerNum == 2 ? true : room.p2Ready;
    final bothReady = p1Ready && p2Ready;

    final updates = <String, dynamic>{
      if (playerNum == 1) 'p1_secret_id': characterId,
      if (playerNum == 1) 'p1_ready': true,
      if (playerNum == 2) 'p2_secret_id': characterId,
      if (playerNum == 2) 'p2_ready': true,
      if (bothReady) 'phase': OnlineRoomPhase.playing.name,
      'updated_at': DateTime.now().toIso8601String(),
    };

    await _client
        .from('game_rooms')
        .update(updates)
        .eq('room_code', room.roomCode);
  }

  Future<void> askQuestion({
    required String roomCode,
    required int playerNum,
    required String question,
  }) async {
    final clean = question.trim().toUpperCase();
    if (clean.isEmpty) return;
    await _client.from('game_rooms').update({
      'pending_question': clean,
      'pending_answer': null,
      'question_by': playerNum,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('room_code', roomCode);
  }

  Future<void> answerQuestion({
    required OnlineRoom room,
    required bool answerYes,
  }) async {
    final answerText = answerYes ? 'EVET' : 'HAYIR';
    final updatedHistory = [
      ...room.questionHistory,
      if (room.pendingQuestion != null && room.questionBy != null)
        QuestionLogEntry(
          askedBy: room.questionBy!,
          question: room.pendingQuestion!,
          answer: answerText,
        ),
    ];

    await _client.from('game_rooms').update({
      'pending_answer': answerText,
      'question_history': updatedHistory.map((e) => e.toJson()).toList(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('room_code', room.roomCode);
  }

  Future<void> endTurn({
    required String roomCode,
    required int currentTurn,
  }) async {
    final nextTurn = currentTurn == 1 ? 2 : 1;
    await _client.from('game_rooms').update({
      'turn': nextTurn,
      'pending_question': null,
      'pending_answer': null,
      'question_by': null,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('room_code', roomCode);
  }

  Future<void> makeFinalGuess({
    required OnlineRoom room,
    required int playerNum,
    required Character guessedCharacter,
  }) async {
    final opponentNum = playerNum == 1 ? 2 : 1;
    final opponentSecretId = room.secretIdForPlayer(opponentNum);
    final isCorrect = guessedCharacter.id == opponentSecretId;
    final winner = isCorrect ? playerNum : opponentNum;
    final askerName = room.nameForPlayer(playerNum);

    final newP1Score = winner == 1 ? room.p1Score + 1 : room.p1Score;
    final newP2Score = winner == 2 ? room.p2Score + 1 : room.p2Score;

    final summary = isCorrect
        ? '$askerName DOĞRU BİLDİ!'
        : '$askerName YANLIŞ TAHMİN YAPTI (${guessedCharacter.name})!';

    await _client.from('game_rooms').update({
      'phase': OnlineRoomPhase.roundOver.name,
      'p1_score': newP1Score,
      'p2_score': newP2Score,
      'last_guess_by': playerNum,
      'last_guess_id': guessedCharacter.id,
      'round_winner': winner,
      'round_summary': summary,
      'pending_question': null,
      'pending_answer': null,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('room_code', room.roomCode);
  }

  Future<void> startNextRound({required OnlineRoom room}) async {
    final resetMatch = room.isMatchOver;
    await _client.from('game_rooms').update({
      'phase': OnlineRoomPhase.pickingSecrets.name,
      'turn': 1,
      'round_number': resetMatch ? 1 : room.roundNumber + 1,
      'p1_score': resetMatch ? 0 : room.p1Score,
      'p2_score': resetMatch ? 0 : room.p2Score,
      'p1_secret_id': null,
      'p2_secret_id': null,
      'p1_ready': false,
      'p2_ready': false,
      'pending_question': null,
      'pending_answer': null,
      'question_by': null,
      'question_history': <Map<String, dynamic>>[],
      'last_guess_by': null,
      'last_guess_id': null,
      'round_winner': null,
      'round_summary': null,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('room_code', room.roomCode);
  }
}
