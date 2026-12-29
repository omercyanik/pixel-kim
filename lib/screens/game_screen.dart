import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/character.dart';
import '../services/retro_audio.dart';
import '../state/app_settings.dart';
import '../state/game_controller.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/character_card.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/privacy_curtain.dart';
import '../widgets/retro_modals.dart';
import '../widgets/retro_widgets.dart';

/// Main gameplay screen orchestrating:
/// - 02. Secret Character Pick Screen
/// - Privacy Curtain (Pass & Play handoff)
/// - Game Board (24-card 3D flip grid + hold-to-peek secret card + hints + final guess)
/// - 03. Round Over Screen
class GameScreen extends StatefulWidget {
  final CharacterSet characterSet;
  final String player1Name;
  final String player2Name;
  final int bestOfRounds;
  final GameMode gameMode;
  final AppSettings settings;
  final PlayerStatsStore? stats;

  const GameScreen({
    super.key,
    required this.characterSet,
    required this.player1Name,
    required this.player2Name,
    required this.bestOfRounds,
    this.gameMode = GameMode.classic,
    required this.settings,
    this.stats,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller;
  bool _isGuessMode = false;
  Timer? _blitzTimer;
  int _blitzSecondsLeft = 15;
  bool _roundRecorded = false;

  @override
  void initState() {
    super.initState();
    _controller = GameController(
      characterSet: widget.characterSet,
      player1Name: widget.player1Name,
      player2Name: widget.player2Name,
      bestOfRounds: widget.bestOfRounds,
      gameMode: widget.gameMode,
    );
    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (_controller.phase == GamePhase.playing &&
        widget.gameMode == GameMode.blitz15 &&
        _blitzTimer == null) {
      _startBlitzTimer();
    } else if (_controller.phase != GamePhase.playing) {
      _stopBlitzTimer();
    }

    if (_controller.phase == GamePhase.roundOver && !_roundRecorded) {
      _roundRecorded = true;
      widget.stats?.recordTwoPlayerRound(
        player1: _controller.player1Name,
        player2: _controller.player2Name,
        winnerNum: _controller.roundWinner ?? 1,
      );
      if (_controller.secretP1 != null) {
        widget.stats?.recordCharacterPicked(_controller.secretP1!.id);
      }
      if (_controller.secretP2 != null) {
        widget.stats?.recordCharacterPicked(_controller.secretP2!.id);
      }
    } else if (_controller.phase != GamePhase.roundOver) {
      _roundRecorded = false;
    }
  }

  void _startBlitzTimer() {
    _stopBlitzTimer();
    _blitzSecondsLeft = 15;
    _blitzTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _controller.phase != GamePhase.playing) {
        t.cancel();
        return;
      }
      setState(() => _blitzSecondsLeft--);
      if (_blitzSecondsLeft <= 0) {
        t.cancel();
        _blitzTimer = null;
        RetroAudio.playLose();
        _isGuessMode = false;
        _controller.endTurn();
      }
    });
  }

  void _stopBlitzTimer() {
    _blitzTimer?.cancel();
    _blitzTimer = null;
  }

  @override
  void dispose() {
    _stopBlitzTimer();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleExit() async {
    final confirm = await showExitGameModal(context);
    if (confirm && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleCardTapOnBoard(Character character) async {
    if (_isGuessMode) {
      final confirmed = await showFinalGuessConfirmModal(
        context,
        character: character,
      );
      if (confirmed && mounted) {
        final isCorrect = character.id == _controller.opponentSecret?.id;
        setState(() => _isGuessMode = false);
        _controller.makeFinalGuess(character);
        if (isCorrect) {
          RetroAudio.playWin();
        } else {
          RetroAudio.playLose();
        }
      }
      return;
    }

    _controller.toggleEliminateCard(character.id);
  }

  Future<void> _openHints() async {
    final chosen = await showQuestionHintsSheet(
      context,
      hints: widget.characterSet.suggestedQuestions,
    );
    if (chosen != null && mounted) {
      _controller.setActiveQuestion(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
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
                    rightText:
                        'TUR ${_controller.roundNumber}/${_controller.bestOfRounds}',
                  ),
                  Expanded(child: _buildPhaseBody()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhaseBody() {
    switch (_controller.phase) {
      case GamePhase.handoffToPickP1:
        return PrivacyCurtain(
          playerName: _controller.player1Name,
          headline: 'TELEFONU DEVRET • GİZLİ SEÇİM',
          instruction:
              '${_controller.player2Name} ekrana bakmasın!\nHazır olduğunda kendi gizli karakterini seç.',
          accentColor: RetroColors.mustard,
          enableHaptics: widget.settings.hapticFeedback,
          onReady: _controller.proceedFromPrivacyCurtain,
        );
      case GamePhase.pickSecretP1:
      case GamePhase.pickSecretP2:
        return _buildSecretPickView();
      case GamePhase.handoffToPickP2:
        return PrivacyCurtain(
          playerName: _controller.player2Name,
          headline: 'TELEFONU DEVRET • GİZLİ SEÇİM',
          instruction:
              '${_controller.player1Name} seçimini yaptı!\nŞimdi telefonu ${_controller.player2Name} oyuncusuna ver.',
          accentColor: RetroColors.terracotta,
          enableHaptics: widget.settings.hapticFeedback,
          onReady: _controller.proceedFromPrivacyCurtain,
        );
      case GamePhase.handoffToTurn:
        return PrivacyCurtain(
          playerName: _controller.currentPlayerName,
          headline: 'SIRA DEĞİŞİMİ • GİZLİLİK PERDESİ',
          instruction:
              'Telefonu ${_controller.currentPlayerName} oyuncusuna ver.\nKendi 24\'lü tahtanı görmek için dokun.',
          accentColor: _controller.currentPlayer == 1
              ? RetroColors.mustard
              : RetroColors.terracotta,
          enableHaptics: widget.settings.hapticFeedback,
          onReady: () {
            setState(() => _isGuessMode = false);
            _controller.proceedFromPrivacyCurtain();
          },
        );
      case GamePhase.playing:
        return _buildGameBoardView();
      case GamePhase.roundOver:
        return _buildRoundOverView();
    }
  }

  // =========================================================================
  // 02. SECRET CHARACTER PICK SCREEN
  // =========================================================================
  Widget _buildSecretPickView() {
    final chars = widget.characterSet.characters;
    final selected = _controller.pendingPick;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Column(
      children: [
        // Mustard Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: const BoxDecoration(
            color: RetroColors.mustard,
            border: Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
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
              GestureDetector(
                onTap: _handleExit,
                child: Container(
                  padding: const EdgeInsets.all(4),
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
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Text(
            '${_controller.currentPlayerName}: KİM OLDUĞUNU KİMSE GÖRMESİN!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            itemCount: chars.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, index) {
              final character = chars[index];
              final isSelected = selected?.id == character.id;
              return CharacterCard(
                key: ValueKey('pick_${character.id}'),
                character: character,
                isSelected: isSelected,
                enableHaptics: widget.settings.hapticFeedback,
                onTap: () => _controller.selectPendingPick(character),
              );
            },
          ),
        ),
        // Bottom Action Bar
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: const BoxDecoration(
            color: RetroColors.creamDark,
            border: Border(
              top: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: RetroButton(
                      label: 'RASTGELE SEÇ',
                      icon: Icons.casino,
                      backgroundColor: RetroColors.mustard,
                      textColor: RetroColors.charcoal,
                      fontSize: 12,
                      enableHaptics: widget.settings.hapticFeedback,
                      onPressed: _controller.pickRandomPending,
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
                      enableHaptics: widget.settings.hapticFeedback,
                      onPressed:
                          selected == null ? null : _controller.confirmSecretPick,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                selected == null
                    ? '0 / 24 SEÇİLDİ'
                    : '1 / 24 SEÇİLDİ • ${selected.name}',
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: RetroColors.charcoal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // MAIN GAME BOARD SCREEN
  // =========================================================================
  Widget _buildGameBoardView() {
    final chars = _controller.currentBoardOrder;
    final eliminated = _controller.currentEliminated;
    final secret = _controller.currentPlayerSecret!;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;
    final forceGuess = _controller.mustGuessNow;

    return Column(
      children: [
        // Top Player + Hold-to-Peek Bar
        Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: RetroColors.mustard,
            border: Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            children: [
              // Hold-to-Peek 3D flipping secret card
              HoldToPeekSecretCard(
                key: ValueKey('peek_${_controller.currentPlayer}_${secret.id}'),
                secretCharacter: secret,
                enableHaptics: widget.settings.hapticFeedback,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_controller.currentPlayerName} • SENİN SIRAN',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isGuessMode
                          ? 'TAHMİN ETMEK İSTEDİĞİN KARTA DOKUN!'
                          : 'RAKİBİN GİZLİ KİŞİSİNİ BUL!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: const ['Consolas', 'monospace'],
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: _isGuessMode
                            ? RetroColors.terracotta
                            : RetroColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.creamLight,
                            shadowOffset: 0,
                          ),
                          child: Text(
                            'SKOR: ${_controller.scoreP1}-${_controller.scoreP2}',
                            style: const TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: RetroColors.charcoal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.creamLight,
                            shadowOffset: 0,
                          ),
                          child: Text(
                            '${_controller.remainingOpenCount}/24 KALAN',
                            style: const TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: RetroColors.charcoal,
                            ),
                          ),
                        ),
                      ],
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
        // Mode / Joker Strip (Blitz timer, 5-Question limit, Bluff, and 3 Jokers)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: const BoxDecoration(
            color: RetroColors.creamDark,
            border: Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (widget.gameMode == GameMode.blitz15) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: RetroTheme.pixelBox(
                      color: _blitzSecondsLeft <= 5
                          ? RetroColors.terracotta
                          : RetroColors.charcoal,
                      shadowOffset: 0,
                    ),
                    child: Text(
                      '⏱️ ${_blitzSecondsLeft}SN',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (widget.gameMode == GameMode.fiveQuestions) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: RetroTheme.pixelBox(
                      color: forceGuess
                          ? RetroColors.terracotta
                          : RetroColors.mustard,
                      shadowOffset: 0,
                    ),
                    child: Text(
                      forceGuess
                          ? 'TAHMİN ZORUNLU!'
                          : 'SORU: ${_controller.questionsRemaining}/5',
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: const ['Consolas', 'monospace'],
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: forceGuess
                            ? RetroColors.onAccent
                            : RetroColors.charcoal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (widget.gameMode == GameMode.bluff) ...[
                  RetroButton(
                    label: _controller.isBluffArmedThisTurn
                        ? '🃏 BLÖF AKTİF'
                        : '🃏 BLÖF YAP',
                    backgroundColor: RetroColors.mustard,
                    fontSize: 9.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    onPressed: _controller.canArmBluff
                        ? _controller.armBluff
                        : null,
                  ),
                  const SizedBox(width: 5),
                  RetroButton(
                    label: '🚨 BLÖF YAKALA!',
                    backgroundColor: RetroColors.terracotta,
                    textColor: RetroColors.onAccent,
                    fontSize: 9.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    onPressed: _controller.canCallBluff
                        ? () {
                            _controller.callBluff();
                            RetroAudio.playWin();
                          }
                        : null,
                  ),
                  const SizedBox(width: 6),
                ],
                // 3 Jokers
                RetroButton(
                  label: '🔍 RÖNTGEN',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 9.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  onPressed: _controller.canUseXRay
                      ? () {
                          _controller.useXRayJoker();
                          RetroAudio.playSelect();
                        }
                      : null,
                ),
                const SizedBox(width: 5),
                RetroButton(
                  label: '⚡ ÇİFT SORU',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 9.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  onPressed: _controller.canUseDoubleTurn
                      ? () {
                          _controller.useDoubleTurnJoker();
                          RetroAudio.playSelect();
                        }
                      : null,
                ),
                const SizedBox(width: 5),
                RetroButton(
                  label: '🌪️ KARIŞTIR',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 9.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  onPressed: _controller.canUseShuffle
                      ? () {
                          _controller.useShuffleOpponentJoker();
                          RetroAudio.playSelect();
                        }
                      : null,
                ),
              ],
            ),
          ),
        ),
        if (_controller.jokerBanner != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: RetroColors.charcoal,
            child: Text(
              _controller.jokerBanner!,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: RetroColors.mustard,
              ),
            ),
          ),
        // Active Question Banner (if user picked a hint)
        if (_controller.activeQuestionBanner != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: RetroColors.charcoal,
              border: Border(
                bottom: BorderSide(color: RetroColors.charcoal, width: 2),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline,
                  size: 14,
                  color: RetroColors.mustard,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'SORU: ${_controller.activeQuestionBanner}',
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.mustard,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _controller.clearActiveQuestion,
                  child: const Icon(
                    Icons.close,
                    size: 14,
                    color: RetroColors.creamLight,
                  ),
                ),
              ],
            ),
          ),
        // Guess Mode Banner
        if (_isGuessMode)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: RetroColors.terracotta,
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'SON TAHMİN MODU: RAKİBİN KARTINI SEÇ!',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.onAccent,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _isGuessMode = false),
                  child: const Text(
                    'İPTAL',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.mustard,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // 24-Card 3D Flip Grid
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
              final character = chars[index];
              final isElim = eliminated.contains(character.id);
              return CharacterCard(
                key: ValueKey(
                  'board_p${_controller.currentPlayer}_${character.id}',
                ),
                character: character,
                isEliminated: isElim,
                isSelected: _isGuessMode && !isElim,
                enableHaptics: widget.settings.hapticFeedback,
                onTap: () => _handleCardTapOnBoard(character),
              );
            },
          ),
        ),
        // Bottom Controls Bar
        Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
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
                  label: 'İPUÇLARI',
                  icon: Icons.lightbulb_outline,
                  backgroundColor: RetroColors.creamLight,
                  textColor: RetroColors.charcoal,
                  fontSize: 11,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  enableHaptics: widget.settings.hapticFeedback,
                  onPressed: _openHints,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: RetroButton(
                  label: _isGuessMode ? 'İPTAL' : 'TAHMİN ET',
                  icon: Icons.gps_fixed,
                  backgroundColor: RetroColors.terracotta,
                  textColor: RetroColors.onAccent,
                  fontSize: 11,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  enableHaptics: widget.settings.hapticFeedback,
                  onPressed: () => setState(() => _isGuessMode = !_isGuessMode),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: RetroButton(
                  label: forceGuess ? 'TAHMİN ET!' : 'DEVRET',
                  icon: forceGuess ? Icons.gps_fixed : Icons.swap_horiz,
                  backgroundColor: RetroColors.mustard,
                  textColor: RetroColors.charcoal,
                  fontSize: 11,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  enableHaptics: widget.settings.hapticFeedback,
                  onPressed: forceGuess
                      ? () => setState(() => _isGuessMode = true)
                      : () {
                          setState(() => _isGuessMode = false);
                          _controller.endTurn();
                        },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // 03. ROUND OVER SCREEN ('TUR TAMAMLANDI!')
  // =========================================================================
  Widget _buildRoundOverView() {
    final winnerNum = _controller.roundWinner ?? 1;
    final winnerName =
        winnerNum == 1 ? _controller.player1Name : _controller.player2Name;
    final p1Char = _controller.secretP1!;
    final p2Char = _controller.secretP2!;
    final matchOver = _controller.isMatchOver;

    return Column(
      children: [
        // Terracotta Top Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: const BoxDecoration(
            color: RetroColors.terracotta,
            border: Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events, color: RetroColors.mustard, size: 22),
              const SizedBox(width: 8),
              Text(
                matchOver ? 'MAÇ TAMAMLANDI!' : 'TUR TAMAMLANDI!',
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: RetroColors.onAccent,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.emoji_events, color: RetroColors.mustard, size: 22),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                // Pixel confetti row (sharp squares!)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Container(width: 8, height: 8, color: RetroColors.terracotta),
                    Container(width: 6, height: 6, color: RetroColors.mustard),
                    Container(width: 8, height: 8, color: RetroColors.charcoal),
                    Container(width: 6, height: 6, color: RetroColors.terracotta),
                    Container(width: 8, height: 8, color: RetroColors.mustard),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '$winnerName\nKAZANDI!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.mustard,
                    height: 1.05,
                    shadows: [
                      Shadow(
                        color: RetroColors.charcoal,
                        offset: Offset(2, 2),
                      ),
                    ],
                  ),
                ),
                if (_controller.roundSummary != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _controller.roundSummary!,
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
                // Side-by-side secret reveal cards
                Row(
                  children: [
                    Expanded(
                      child: _RevealCard(
                        playerName: _controller.player1Name,
                        character: p1Char,
                        isWinner: winnerNum == 1,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _RevealCard(
                        playerName: _controller.player2Name,
                        character: p2Char,
                        isWinner: winnerNum == 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Score bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: RetroTheme.pixelBox(
                    color: RetroColors.creamLight,
                    shadowOffset: 2,
                  ),
                  child: Text(
                    'SKOR: ${_controller.scoreP1} - ${_controller.scoreP2}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.charcoal,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                RetroButton(
                  label: matchOver ? 'YENİ MAÇ' : 'YENİ TUR',
                  icon: Icons.play_arrow,
                  backgroundColor: RetroColors.terracotta,
                  textColor: RetroColors.onAccent,
                  expand: true,
                  fontSize: 15,
                  enableHaptics: widget.settings.hapticFeedback,
                  onPressed: _controller.startNextRound,
                ),
                const SizedBox(height: 10),
                RetroButton(
                  label: 'ANA MENÜ',
                  backgroundColor: RetroColors.creamLight,
                  textColor: RetroColors.charcoal,
                  expand: true,
                  fontSize: 14,
                  enableHaptics: widget.settings.hapticFeedback,
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RevealCard extends StatelessWidget {
  final String playerName;
  final Character character;
  final bool isWinner;

  const _RevealCard({
    required this.playerName,
    required this.character,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: RetroTheme.pixelBox(
        color: RetroColors.creamLight,
        borderColor: RetroColors.charcoal,
        shadowOffset: 2,
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            decoration: BoxDecoration(
              color: isWinner ? RetroColors.mustard : RetroColors.creamDark,
              border: const Border(
                bottom: BorderSide(color: RetroColors.charcoal, width: 2),
              ),
            ),
            child: Text(
              playerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: RetroColors.charcoal,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: RetroColors.charcoal, width: 2),
                  ),
                  child: PixelAvatar(character: character, size: 72),
                ),
                const SizedBox(height: 8),
                Text(
                  character.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.charcoal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isWinner ? '✓ BİLDİ!' : 'ELENDİ',
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: const ['Consolas', 'monospace'],
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isWinner
                        ? const Color(0xFF2D6A4F)
                        : RetroColors.terracotta,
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
