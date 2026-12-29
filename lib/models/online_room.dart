enum OnlineRoomPhase {
  waitingForP2,
  pickingSecrets,
  playing,
  roundOver;

  static OnlineRoomPhase fromString(String value) {
    return OnlineRoomPhase.values.firstWhere(
      (e) => e.name == value,
      orElse: () => OnlineRoomPhase.waitingForP2,
    );
  }
}

class QuestionLogEntry {
  final int askedBy;
  final String question;
  final String answer; // 'EVET' or 'HAYIR'

  const QuestionLogEntry({
    required this.askedBy,
    required this.question,
    required this.answer,
  });

  factory QuestionLogEntry.fromJson(Map<String, dynamic> json) {
    return QuestionLogEntry(
      askedBy: (json['askedBy'] as num?)?.toInt() ?? 1,
      question: json['question'] as String? ?? '',
      answer: json['answer'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'askedBy': askedBy,
        'question': question,
        'answer': answer,
      };
}

class OnlineRoom {
  final String roomCode;
  final String setId;
  final int bestOf;
  final OnlineRoomPhase phase;
  final int turn; // 1 or 2
  final int roundNumber;

  final String p1Name;
  final String? p1SecretId;
  final int p1Score;
  final bool p1Ready;

  final String? p2Name;
  final String? p2SecretId;
  final int p2Score;
  final bool p2Ready;

  final String? pendingQuestion;
  final String? pendingAnswer;
  final int? questionBy;
  final List<QuestionLogEntry> questionHistory;

  final int? lastGuessBy;
  final String? lastGuessId;
  final int? roundWinner;
  final String? roundSummary;

  const OnlineRoom({
    required this.roomCode,
    required this.setId,
    required this.bestOf,
    required this.phase,
    required this.turn,
    required this.roundNumber,
    required this.p1Name,
    this.p1SecretId,
    required this.p1Score,
    required this.p1Ready,
    this.p2Name,
    this.p2SecretId,
    required this.p2Score,
    required this.p2Ready,
    this.pendingQuestion,
    this.pendingAnswer,
    this.questionBy,
    this.questionHistory = const [],
    this.lastGuessBy,
    this.lastGuessId,
    this.roundWinner,
    this.roundSummary,
  });

  int get winsNeeded => (bestOf ~/ 2) + 1;
  bool get isMatchOver => p1Score >= winsNeeded || p2Score >= winsNeeded;

  String nameForPlayer(int playerNum) =>
      playerNum == 1 ? p1Name : (p2Name ?? 'OYUNCU 2');

  String? secretIdForPlayer(int playerNum) =>
      playerNum == 1 ? p1SecretId : p2SecretId;

  bool isPlayerReady(int playerNum) => playerNum == 1 ? p1Ready : p2Ready;

  factory OnlineRoom.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['question_history'];
    final history = <QuestionLogEntry>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map<String, dynamic>) {
          history.add(QuestionLogEntry.fromJson(item));
        } else if (item is Map) {
          history.add(
            QuestionLogEntry.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return OnlineRoom(
      roomCode: json['room_code'] as String? ?? '',
      setId: json['set_id'] as String? ?? 'dragon_throne',
      bestOf: (json['best_of'] as num?)?.toInt() ?? 3,
      phase: OnlineRoomPhase.fromString(json['phase'] as String? ?? ''),
      turn: (json['turn'] as num?)?.toInt() ?? 1,
      roundNumber: (json['round_number'] as num?)?.toInt() ?? 1,
      p1Name: json['p1_name'] as String? ?? 'OYUNCU 1',
      p1SecretId: json['p1_secret_id'] as String?,
      p1Score: (json['p1_score'] as num?)?.toInt() ?? 0,
      p1Ready: json['p1_ready'] as bool? ?? false,
      p2Name: json['p2_name'] as String?,
      p2SecretId: json['p2_secret_id'] as String?,
      p2Score: (json['p2_score'] as num?)?.toInt() ?? 0,
      p2Ready: json['p2_ready'] as bool? ?? false,
      pendingQuestion: json['pending_question'] as String?,
      pendingAnswer: json['pending_answer'] as String?,
      questionBy: (json['question_by'] as num?)?.toInt(),
      questionHistory: history,
      lastGuessBy: (json['last_guess_by'] as num?)?.toInt(),
      lastGuessId: json['last_guess_id'] as String?,
      roundWinner: (json['round_winner'] as num?)?.toInt(),
      roundSummary: json['round_summary'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'room_code': roomCode,
        'set_id': setId,
        'best_of': bestOf,
        'phase': phase.name,
        'turn': turn,
        'round_number': roundNumber,
        'p1_name': p1Name,
        'p1_secret_id': p1SecretId,
        'p1_score': p1Score,
        'p1_ready': p1Ready,
        'p2_name': p2Name,
        'p2_secret_id': p2SecretId,
        'p2_score': p2Score,
        'p2_ready': p2Ready,
        'pending_question': pendingQuestion,
        'pending_answer': pendingAnswer,
        'question_by': questionBy,
        'question_history': questionHistory.map((e) => e.toJson()).toList(),
        'last_guess_by': lastGuessBy,
        'last_guess_id': lastGuessId,
        'round_winner': roundWinner,
        'round_summary': roundSummary,
      };
}
