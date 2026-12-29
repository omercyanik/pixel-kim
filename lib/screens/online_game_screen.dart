import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/character_sets.dart';
import '../models/character.dart';
import '../models/online_room.dart';
import '../services/online_room_service.dart';
import '../state/app_settings.dart';
import '../theme/retro_theme.dart';
import '../widgets/character_card.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_modals.dart';
import '../widgets/retro_widgets.dart';

/// 2-Phone Realtime Game Screen powered by Supabase Realtime.
/// Features:
/// - Waiting room with 4-digit room code & copy button
/// - Simultaneous private secret character pick (no privacy curtain needed!)
/// - Local 24-card 3D flip board (zero network lag)
/// - In-game Question + EVET/HAYIR Answer flow + Question History
/// - Synchronized Final Guess & Round Over scoreboard
class OnlineGameScreen extends StatefulWidget {
  final OnlineRoom initialRoom;
  final int localPlayerNum; // 1 or 2
  final AppSettings settings;

  const OnlineGameScreen({
    super.key,
    required this.initialRoom,
    required this.localPlayerNum,
    required this.settings,
  });

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  final _service = OnlineRoomService();
  final _customQuestionController = TextEditingController();
  final Set<String> _eliminatedIds = {};

  late final Stream<OnlineRoom> _roomStream;
  late final CharacterSet _characterSet;
  Character? _pendingPick;
  bool _isGuessMode = false;
  int _lastRoundSeen = 1;

  @override
  void initState() {
    super.initState();
    _lastRoundSeen = widget.initialRoom.roundNumber;
    _characterSet = CharacterSetsData.allSets.firstWhere(
      (s) => s.id == widget.initialRoom.setId,
      orElse: () => CharacterSetsData.dragonAndThroneSet,
    );
    _roomStream = _service.watchRoom(widget.initialRoom.roomCode);
  }

  @override
  void dispose() {
    _customQuestionController.dispose();
    super.dispose();
  }

  Character _findChar(String? id) {
    return _characterSet.characters.firstWhere(
      (c) => c.id == id,
      orElse: () => _characterSet.characters.first,
    );
  }

  Future<void> _handleExit() async {
    final confirm = await showExitGameModal(context);
    if (confirm && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _askQuestionDialog(OnlineRoom room) async {
    final chosenHint = await showQuestionHintsSheet(
      context,
      hints: _characterSet.suggestedQuestions,
    );
    if (chosenHint != null && mounted) {
      await _service.askQuestion(
        roomCode: room.roomCode,
        playerNum: widget.localPlayerNum,
        question: chosenHint,
      );
    }
  }

  Future<void> _askCustomQuestion(OnlineRoom room) async {
    _customQuestionController.clear();
    final text = await showDialog<String>(
      context: context,
      barrierColor: const Color(0xAA1F2421),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: Container(
          decoration: RetroTheme.pixelBox(
            color: RetroColors.creamLight,
            shadowOffset: 3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  color: RetroColors.mustard,
                  border: Border(
                    bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                  ),
                ),
                child: const Text(
                  'KENDİ SORUNU YAZ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.charcoal,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: _customQuestionController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'ÖRN: KIRMIZI ŞAPKALI MI?',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: RetroButton(
                            label: 'GÖNDER',
                            backgroundColor: RetroColors.terracotta,
                            textColor: RetroColors.onAccent,
                            onPressed: () => Navigator.of(ctx)
                                .pop(_customQuestionController.text),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RetroButton(
                            label: 'İPTAL',
                            backgroundColor: RetroColors.cream,
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (text != null && text.trim().isNotEmpty && mounted) {
      await _service.askQuestion(
        roomCode: room.roomCode,
        playerNum: widget.localPlayerNum,
        question: text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OnlineRoom>(
      initialData: widget.initialRoom,
      stream: _roomStream,
      builder: (context, snapshot) {
        final room = snapshot.data ?? widget.initialRoom;

        // Reset local board eliminations automatically when a new round starts
        if (room.roundNumber != _lastRoundSeen) {
          _lastRoundSeen = room.roundNumber;
          _eliminatedIds.clear();
          _pendingPick = null;
          _isGuessMode = false;
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleExit();
          },
          child: Scaffold(
            backgroundColor: RetroColors.cream,
            body: SafeArea(
              child: Column(
                children: [
                  RetroHandheldBar(
                    rightText: 'ODA ${room.roomCode} • TUR ${room.roundNumber}/${room.bestOf}',
                  ),
                  Expanded(child: _buildPhase(room)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhase(OnlineRoom room) {
    switch (room.phase) {
      case OnlineRoomPhase.waitingForP2:
        return _buildWaitingForP2(room);
      case OnlineRoomPhase.pickingSecrets:
        return _buildSecretPick(room);
      case OnlineRoomPhase.playing:
        return _buildPlayingBoard(room);
      case OnlineRoomPhase.roundOver:
        return _buildRoundOver(room);
    }
  }

  Widget _buildWaitingForP2(OnlineRoom room) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: RetroTheme.pixelBox(
            color: RetroColors.creamLight,
            shadowOffset: 3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  color: RetroColors.mustard,
                  border: Border(
                    bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                  ),
                ),
                child: const Text(
                  'RAKİP BEKLENİYOR...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.charcoal,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'ARKADAŞINA BU 4 HANELİ KODU VER:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.cream,
                        shadowOffset: 2,
                      ),
                      child: Text(
                        room.roomCode,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 8,
                          color: RetroColors.terracotta,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    RetroButton(
                      label: 'KODU KOPYALA',
                      icon: Icons.copy,
                      backgroundColor: RetroColors.mustard,
                      expand: true,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: room.roomCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: RetroColors.charcoal,
                            content: Text(
                              'ODA KODU KOPYALANDI!',
                              style: TextStyle(
                                fontFamily: 'Courier',
                                fontWeight: FontWeight.w900,
                                color: RetroColors.mustard,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    RetroButton(
                      label: 'ODADAN ÇIK',
                      backgroundColor: RetroColors.cream,
                      expand: true,
                      onPressed: _handleExit,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecretPick(OnlineRoom room) {
    final alreadyPicked = room.isPlayerReady(widget.localPlayerNum);
    if (alreadyPicked) {
      final opponentNum = widget.localPlayerNum == 1 ? 2 : 1;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: RetroTheme.pixelBox(
              color: RetroColors.creamLight,
              shadowOffset: 3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'GİZLİ KARTIN HAZIR ✓',
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.terracotta,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${room.nameForPlayer(opponentNum)} GİZLİ KARAKTERİNİ SEÇİYOR...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: RetroColors.charcoal,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final chars = _characterSet.characters;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: const BoxDecoration(
            color: RetroColors.mustard,
            border: Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: const Text(
            'GİZLİ KARAKTERİNİ SEÇ!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: chars.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, index) {
              final c = chars[index];
              return CharacterCard(
                character: c,
                isSelected: _pendingPick?.id == c.id,
                enableHaptics: widget.settings.hapticFeedback,
                onTap: () => setState(() => _pendingPick = c),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: RetroColors.creamDark,
            border: Border(
              top: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: RetroButton(
                  label: 'RASTGELE SEÇ',
                  icon: Icons.casino,
                  backgroundColor: RetroColors.mustard,
                  fontSize: 12,
                  onPressed: () {
                    setState(() {
                      _pendingPick = chars[Random().nextInt(chars.length)];
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: RetroButton(
                  label: 'ONAYLA',
                  backgroundColor: RetroColors.terracotta,
                  textColor: RetroColors.onAccent,
                  fontSize: 12,
                  onPressed: _pendingPick == null
                      ? null
                      : () => _service.submitSecret(
                            room: room,
                            playerNum: widget.localPlayerNum,
                            characterId: _pendingPick!.id,
                          ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayingBoard(OnlineRoom room) {
    final chars = _characterSet.characters;
    final mySecret = _findChar(room.secretIdForPlayer(widget.localPlayerNum));
    final isMyTurn = room.turn == widget.localPlayerNum;
    final opponentNum = widget.localPlayerNum == 1 ? 2 : 1;
    final needsMyAnswer = room.pendingQuestion != null &&
        room.pendingAnswer == null &&
        room.questionBy == opponentNum;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Column(
      children: [
        // Top Status Bar
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isMyTurn ? RetroColors.mustard : RetroColors.creamDark,
            border: const Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            children: [
              HoldToPeekSecretCard(
                secretCharacter: mySecret,
                enableHaptics: widget.settings.hapticFeedback,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMyTurn
                          ? 'SENİN SIRAN!'
                          : '${room.nameForPlayer(opponentNum)} OYNUYOR...',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SKOR: ${room.p1Score}-${room.p2Score} • ${24 - _eliminatedIds.length}/24 KALAN',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _handleExit,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: RetroTheme.pixelBox(
                    color: RetroColors.creamLight,
                    shadowOffset: 0,
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 16,
                    color: RetroColors.charcoal,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Live Question / Answer Banner
        if (room.pendingQuestion != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: RetroColors.charcoal,
              border: Border(
                bottom: BorderSide(color: RetroColors.charcoal, width: 2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${room.nameForPlayer(room.questionBy ?? 1)} SORDU: "${room.pendingQuestion}"',
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.mustard,
                  ),
                ),
                if (room.pendingAnswer != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'CEVAP: ${room.pendingAnswer}',
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.creamLight,
                    ),
                  ),
                ] else if (needsMyAnswer) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: RetroButton(
                          label: '✓ EVET',
                          backgroundColor: RetroColors.mustard,
                          fontSize: 12,
                          onPressed: () => _service.answerQuestion(
                            room: room,
                            answerYes: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RetroButton(
                          label: '✕ HAYIR',
                          backgroundColor: RetroColors.terracotta,
                          textColor: RetroColors.onAccent,
                          fontSize: 12,
                          onPressed: () => _service.answerQuestion(
                            room: room,
                            answerYes: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 4),
                  const Text(
                    'RAKİBİN CEVABI BEKLENİYOR...',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: RetroColors.creamDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
        // 24-Card Local 3D Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: chars.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, index) {
              final c = chars[index];
              final isElim = _eliminatedIds.contains(c.id);
              return CharacterCard(
                key: ValueKey('online_${c.id}'),
                character: c,
                isEliminated: isElim,
                isSelected: _isGuessMode && !isElim,
                enableHaptics: widget.settings.hapticFeedback,
                onTap: () async {
                  if (_isGuessMode && isMyTurn) {
                    final ok = await showFinalGuessConfirmModal(
                      context,
                      character: c,
                    );
                    if (ok && mounted) {
                      setState(() => _isGuessMode = false);
                      await _service.makeFinalGuess(
                        room: room,
                        playerNum: widget.localPlayerNum,
                        guessedCharacter: c,
                      );
                    }
                    return;
                  }
                  setState(() {
                    if (isElim) {
                      _eliminatedIds.remove(c.id);
                    } else {
                      _eliminatedIds.add(c.id);
                    }
                  });
                },
              );
            },
          ),
        ),
        // Bottom Online Controls
        Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: RetroColors.creamDark,
            border: Border(
              top: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: RetroButton(
                  label: 'İPUCU SOR',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isMyTurn ? () => _askQuestionDialog(room) : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: RetroButton(
                  label: 'YAZ',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isMyTurn ? () => _askCustomQuestion(room) : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: RetroButton(
                  label: _isGuessMode ? 'İPTAL' : 'TAHMİN ET',
                  backgroundColor: RetroColors.terracotta,
                  textColor: RetroColors.onAccent,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isMyTurn
                      ? () => setState(() => _isGuessMode = !_isGuessMode)
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: RetroButton(
                  label: 'DEVRET',
                  backgroundColor: RetroColors.mustard,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isMyTurn
                      ? () {
                          setState(() => _isGuessMode = false);
                          _service.endTurn(
                            roomCode: room.roomCode,
                            currentTurn: room.turn,
                          );
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoundOver(OnlineRoom room) {
    final winnerNum = room.roundWinner ?? 1;
    final winnerName = room.nameForPlayer(winnerNum);
    final p1Char = _findChar(room.p1SecretId);
    final p2Char = _findChar(room.p2SecretId);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: RetroTheme.pixelBox(
              color: RetroColors.terracotta,
              shadowOffset: 2,
            ),
            child: Text(
              room.isMatchOver ? 'MAÇ TAMAMLANDI!' : 'TUR TAMAMLANDI!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: RetroColors.onAccent,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$winnerName KAZANDI!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: RetroColors.mustard,
              shadows: [
                Shadow(color: RetroColors.charcoal, offset: Offset(2, 2)),
              ],
            ),
          ),
          if (room.roundSummary != null) ...[
            const SizedBox(height: 6),
            Text(
              room.roundSummary!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: RetroColors.charcoalMuted,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _OnlineRevealCard(
                  name: room.p1Name,
                  character: p1Char,
                  won: winnerNum == 1,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OnlineRevealCard(
                  name: room.p2Name ?? 'OYUNCU 2',
                  character: p2Char,
                  won: winnerNum == 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: RetroTheme.pixelBox(
              color: RetroColors.creamLight,
              shadowOffset: 2,
            ),
            child: Text(
              'SKOR: ${room.p1Score} - ${room.p2Score}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 16),
          RetroButton(
            label: room.isMatchOver ? 'YENİ MAÇ BAŞLAT' : 'YENİ TUR ▶',
            backgroundColor: RetroColors.terracotta,
            textColor: RetroColors.onAccent,
            expand: true,
            onPressed: () => _service.startNextRound(room: room),
          ),
          const SizedBox(height: 10),
          RetroButton(
            label: 'ANA MENÜ',
            backgroundColor: RetroColors.creamLight,
            expand: true,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
    );
  }
}

class _OnlineRevealCard extends StatelessWidget {
  final String name;
  final Character character;
  final bool won;

  const _OnlineRevealCard({
    required this.name,
    required this.character,
    required this.won,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: RetroTheme.pixelBox(
        color: RetroColors.creamLight,
        shadowOffset: 2,
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: won ? RetroColors.mustard : RetroColors.creamDark,
              border: const Border(
                bottom: BorderSide(color: RetroColors.charcoal, width: 2),
              ),
            ),
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                PixelAvatar(character: character, size: 68),
                const SizedBox(height: 6),
                Text(
                  character.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
