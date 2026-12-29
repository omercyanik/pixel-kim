import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../data/character_sets.dart';
import '../models/character.dart';
import '../services/retro_audio.dart';
import '../services/trait_evaluator.dart';
import '../state/app_settings.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/character_card.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_modals.dart';
import '../widgets/retro_widgets.dart';

enum _BotPhase {
  setup,
  pickSecret,
  playerTurn,
  botThinking,
  botAsking,
  gameOver,
}

/// Solo vs Smart AI Bot mode (3 difficulties: ÇAYLAK, DEDEKTİF, USTA).
/// Winning awards Altın coins that can unlock PRO sets!
class SoloBotScreen extends StatefulWidget {
  final AppSettings settings;
  final PlayerStatsStore stats;
  final CharacterSet? initialSet;

  const SoloBotScreen({
    super.key,
    required this.settings,
    required this.stats,
    this.initialSet,
  });

  @override
  State<SoloBotScreen> createState() => _SoloBotScreenState();
}

class _SoloBotScreenState extends State<SoloBotScreen> {
  final _random = Random();

  late CharacterSet _selectedSet;
  BotDifficulty _difficulty = BotDifficulty.detective;
  _BotPhase _phase = _BotPhase.setup;

  Character? _playerSecret;
  Character? _botSecret;
  Character? _pendingPick;

  final Set<String> _playerEliminated = {};
  final Set<String> _playerAskedIds = {};
  final Set<String> _botAskedIds = {};
  late List<Character> _botRemainingCandidates;

  TraitQuestion? _activeBotQuestion;
  String? _statusBanner;
  bool _isGuessMode = false;
  bool _xrayUsed = false;
  int _playerQuestionsCount = 0;
  bool _playerWon = false;
  String _endSummary = '';

  @override
  void initState() {
    super.initState();
    _selectedSet = widget.initialSet ?? CharacterSetsData.dragonAndThroneSet;
    _botRemainingCandidates = List.of(_selectedSet.characters);
  }

  int get _rewardCoins {
    switch (_difficulty) {
      case BotDifficulty.rookie:
        return 25;
      case BotDifficulty.detective:
        return 40;
      case BotDifficulty.master:
        return 60;
    }
  }

  String _diffLabel(BotDifficulty d) {
    switch (d) {
      case BotDifficulty.rookie:
        return 'ÇAYLAK (+25🪙)';
      case BotDifficulty.detective:
        return 'DEDEKTİF (+40🪙)';
      case BotDifficulty.master:
        return 'USTA (+60🪙)';
    }
  }

  void _startPick() {
    setState(() {
      _playerEliminated.clear();
      _playerAskedIds.clear();
      _botAskedIds.clear();
      _botRemainingCandidates = List.of(_selectedSet.characters);
      _botSecret =
          _selectedSet.characters[_random.nextInt(_selectedSet.characters.length)];
      _pendingPick = null;
      _xrayUsed = false;
      _isGuessMode = false;
      _playerQuestionsCount = 0;
      _statusBanner = null;
      _phase = _BotPhase.pickSecret;
    });
  }

  void _confirmPlayerSecret() {
    if (_pendingPick == null) return;
    widget.stats.recordCharacterPicked(_pendingPick!.id);
    setState(() {
      _playerSecret = _pendingPick;
      _pendingPick = null;
      _phase = _BotPhase.playerTurn;
      _statusBanner = 'SENİN SIRAN! BOT\'A BİR SORU SOR VEYA TAHMİN ET.';
    });
  }

  Future<void> _playerAskQuestion() async {
    final available = TraitEvaluator.allQuestions
        .where((q) => !_playerAskedIds.contains(q.id))
        .toList();
    if (available.isEmpty) return;

    final picked = await showModalBottomSheet<TraitQuestion>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) => Container(
        constraints: const BoxConstraints(maxHeight: 440),
        decoration: const BoxDecoration(
          color: RetroColors.cream,
          border: Border(
            top: BorderSide(color: RetroColors.charcoal, width: 3),
            left: BorderSide(color: RetroColors.charcoal, width: 2),
            right: BorderSide(color: RetroColors.charcoal, width: 2),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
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
                  'BOT\'A SORU SOR',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.charcoal,
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: available.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final q = available[i];
                    return RetroButton(
                      label: q.text,
                      backgroundColor: RetroColors.creamLight,
                      expand: true,
                      fontSize: 12,
                      onPressed: () => Navigator.of(ctx).pop(q),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked == null || !mounted || _botSecret == null) return;
    final answer = picked.predicate(_botSecret!);
    RetroAudio.playSelect();
    setState(() {
      _playerAskedIds.add(picked.id);
      _playerQuestionsCount++;
      _statusBanner =
          'SORUN: ${picked.text} → BOT: ${answer ? "✓ EVET!" : "✕ HAYIR!"}';
    });
  }

  void _useXRay() {
    if (_xrayUsed || _botSecret == null) return;
    final clue = TraitEvaluator.generateXRayClue(_botSecret!, random: _random);
    RetroAudio.playSelect();
    setState(() {
      _xrayUsed = true;
      _statusBanner = '🔍 RÖNTGEN: $clue';
    });
  }

  Future<void> _endPlayerTurn() async {
    setState(() {
      _isGuessMode = false;
      _phase = _BotPhase.botThinking;
      _statusBanner = '🤖 BOT DÜŞÜNÜYOR...';
    });

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    // Bot guesses if narrowed down enough
    final guessThreshold = _difficulty == BotDifficulty.master ? 1 : 2;
    if (_botRemainingCandidates.length <= guessThreshold) {
      final botGuess = _botRemainingCandidates.isNotEmpty
          ? _botRemainingCandidates[_random.nextInt(_botRemainingCandidates.length)]
          : _selectedSet.characters.first;
      final botCorrect = botGuess.id == _playerSecret?.id;
      _finishGame(
        playerWon: !botCorrect,
        summary: botCorrect
            ? '🤖 BOT SENİ BULDU: ${botGuess.name}!'
            : '🤖 BOT YANLIŞ TAHMİN YAPTI (${botGuess.name})! SEN KAZANDIN!',
      );
      return;
    }

    final question = TraitEvaluator.pickBotQuestion(
      remainingCandidates: _botRemainingCandidates,
      askedQuestionIds: _botAskedIds,
      difficulty: _difficulty,
      random: _random,
    );
    _botAskedIds.add(question.id);
    setState(() {
      _activeBotQuestion = question;
      _phase = _BotPhase.botAsking;
    });
  }

  void _answerBot(bool yes) {
    final q = _activeBotQuestion;
    if (q == null) return;
    setState(() {
      _botRemainingCandidates =
          _botRemainingCandidates.where((c) => q.predicate(c) == yes).toList();
      if (_botRemainingCandidates.isEmpty) {
        _botRemainingCandidates = List.of(_selectedSet.characters);
      }
      _activeBotQuestion = null;
      _phase = _BotPhase.playerTurn;
      _statusBanner =
          'SENİN SIRAN! (BOT KALAN ADAY: ${_botRemainingCandidates.length}/24)';
    });
  }

  void _finishGame({required bool playerWon, required String summary}) {
    widget.stats.recordSoloBotResult(
      playerWon: playerWon,
      questionsUsed: _playerQuestionsCount,
      rewardCoins: _rewardCoins,
    );
    if (playerWon) {
      RetroAudio.playWin();
    } else {
      RetroAudio.playLose();
    }
    setState(() {
      _playerWon = playerWon;
      _endSummary = summary;
      _phase = _BotPhase.gameOver;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            RetroHandheldBar(rightText: '🤖 BOTA KARŞI • ${_selectedSet.title}'),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _BotPhase.setup:
        return _buildSetup();
      case _BotPhase.pickSecret:
        return _buildPickSecret();
      case _BotPhase.playerTurn:
      case _BotPhase.botThinking:
      case _BotPhase.botAsking:
        return _buildBoard();
      case _BotPhase.gameOver:
        return _buildGameOver();
    }
  }

  Widget _buildSetup() {
    final unlockedSets = CharacterSetsData.allSets
        .where(
          (s) =>
              !s.isPro ||
              widget.settings.isProUnlocked ||
              widget.stats.isSetUnlockedWithCoins(s.id),
        )
        .toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: const BoxDecoration(
            color: RetroColors.mustard,
            border: Border(
              bottom: BorderSide(color: RetroColors.charcoal, width: 2),
            ),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: RetroTheme.pixelBox(
                    color: RetroColors.creamLight,
                    shadowOffset: 0,
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    size: 16,
                    color: RetroColors.charcoal,
                  ),
                ),
              ),
              const Expanded(
                child: Text(
                  '🤖 AKILLI BOT\'A KARŞI',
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
              const SizedBox(width: 28),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'ZORLUK SEÇ (KAZANINCA ALTIN VERİR):',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              ...BotDifficulty.values.map((d) {
                final sel = _difficulty == d;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: RetroButton(
                    label: _diffLabel(d),
                    backgroundColor:
                        sel ? RetroColors.mustard : RetroColors.creamLight,
                    expand: true,
                    onPressed: () => setState(() => _difficulty = d),
                  ),
                );
              }),
              const SizedBox(height: 14),
              const Text(
                'SET SEÇ:',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: unlockedSets.map((s) {
                  final sel = _selectedSet.id == s.id;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSet = s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: RetroTheme.pixelBox(
                        color: sel ? RetroColors.mustard : RetroColors.creamLight,
                        shadowOffset: sel ? 0 : 2,
                      ),
                      child: Text(
                        s.title,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              RetroButton(
                label: 'BOT\'A KARŞI BAŞLA ▶',
                backgroundColor: RetroColors.terracotta,
                textColor: RetroColors.onAccent,
                expand: true,
                fontSize: 15,
                onPressed: _startPick,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPickSecret() {
    final chars = _selectedSet.characters;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Column(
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
            'GİZLİ KARAKTERİNİ SEÇ!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 15,
              fontWeight: FontWeight.w900,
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
            itemBuilder: (_, idx) {
              final c = chars[idx];
              return CharacterCard(
                character: c,
                isSelected: _pendingPick?.id == c.id,
                onTap: () => setState(() => _pendingPick = c),
              );
            },
          ),
        ),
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
                  label: 'RASTGELE',
                  icon: Icons.casino,
                  backgroundColor: RetroColors.mustard,
                  onPressed: () => setState(() {
                    _pendingPick = chars[_random.nextInt(chars.length)];
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RetroButton(
                  label: 'ONAYLA',
                  backgroundColor: RetroColors.terracotta,
                  textColor: RetroColors.onAccent,
                  onPressed: _pendingPick == null ? null : _confirmPlayerSecret,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBoard() {
    final chars = _selectedSet.characters;
    final isPlayerTurn = _phase == _BotPhase.playerTurn;
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Column(
      children: [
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
              HoldToPeekSecretCard(secretCharacter: _playerSecret!),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPlayerTurn ? 'SENİN SIRAN!' : '🤖 BOT SIRASI',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SEN: ${24 - _playerEliminated.length}/24 • BOT: ${_botRemainingCandidates.length}/24',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: RetroTheme.pixelBox(
                    color: RetroColors.creamLight,
                    shadowOffset: 0,
                  ),
                  child: const Icon(Icons.close, size: 16),
                ),
              ),
            ],
          ),
        ),
        if (_statusBanner != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: RetroColors.charcoal,
            child: Text(
              _statusBanner!,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: RetroColors.mustard,
              ),
            ),
          ),
        if (_phase == _BotPhase.botAsking && _activeBotQuestion != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: RetroColors.creamLight,
              border: Border(
                bottom: BorderSide(color: RetroColors.charcoal, width: 2),
              ),
            ),
            child: Column(
              children: [
                Text(
                  '🤖 BOT SORUYOR: "${_activeBotQuestion!.text}"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: RetroButton(
                        label: '✓ EVET',
                        backgroundColor: RetroColors.mustard,
                        onPressed: () => _answerBot(true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RetroButton(
                        label: '✕ HAYIR',
                        backgroundColor: RetroColors.terracotta,
                        textColor: RetroColors.onAccent,
                        onPressed: () => _answerBot(false),
                      ),
                    ),
                  ],
                ),
              ],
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
            itemBuilder: (_, idx) {
              final c = chars[idx];
              final elim = _playerEliminated.contains(c.id);
              return CharacterCard(
                character: c,
                isEliminated: elim,
                isSelected: _isGuessMode && !elim,
                onTap: () async {
                  if (_isGuessMode && isPlayerTurn) {
                    final ok =
                        await showFinalGuessConfirmModal(context, character: c);
                    if (ok && mounted) {
                      final correct = c.id == _botSecret?.id;
                      _finishGame(
                        playerWon: correct,
                        summary: correct
                            ? 'TEBRİKLER! BOT\'UN KARTINI BİLDİN!'
                            : 'YANLIŞ TAHMİN! BOT\'UN KARTI ${_botSecret!.name} İDİ.',
                      );
                    }
                    return;
                  }
                  setState(() {
                    if (elim) {
                      _playerEliminated.remove(c.id);
                    } else {
                      _playerEliminated.add(c.id);
                    }
                  });
                },
              );
            },
          ),
        ),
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
                  label: 'SORU SOR',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isPlayerTurn ? _playerAskQuestion : null,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: RetroButton(
                  label: _xrayUsed ? 'RÖNTGEN ✕' : '🔍 RÖNTGEN',
                  backgroundColor: RetroColors.creamLight,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: (isPlayerTurn && !_xrayUsed) ? _useXRay : null,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: RetroButton(
                  label: _isGuessMode ? 'İPTAL' : 'TAHMİN ET',
                  backgroundColor: RetroColors.terracotta,
                  textColor: RetroColors.onAccent,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isPlayerTurn
                      ? () => setState(() => _isGuessMode = !_isGuessMode)
                      : null,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: RetroButton(
                  label: 'DEVRET',
                  backgroundColor: RetroColors.mustard,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  onPressed: isPlayerTurn ? _endPlayerTurn : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGameOver() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(18),
          decoration: RetroTheme.pixelBox(
            color: RetroColors.creamLight,
            shadowOffset: 3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _playerWon ? 'KAZANDIN!' : 'BOT KAZANDI!',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: const ['Consolas', 'monospace'],
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: _playerWon ? RetroColors.mustard : RetroColors.terracotta,
                  shadows: const [
                    Shadow(color: RetroColors.charcoal, offset: Offset(2, 2)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _endSummary,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      const Text('SENİN KARTIN',
                          style: TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 10,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      PixelAvatar(character: _playerSecret!, size: 68),
                      Text(_playerSecret!.name,
                          style: const TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 10,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                  Column(
                    children: [
                      const Text('BOT\'UN KARTI',
                          style: TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 10,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      PixelAvatar(character: _botSecret!, size: 68),
                      Text(_botSecret!.name,
                          style: const TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 10,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _playerWon ? '+$_rewardCoins ALTIN KAZANDIN! 🪙' : '+5 KATILIM ALTINI 🪙',
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: RetroColors.terracotta,
                ),
              ),
              const SizedBox(height: 14),
              RetroButton(
                label: 'TEKRAR OYNA',
                backgroundColor: RetroColors.terracotta,
                textColor: RetroColors.onAccent,
                expand: true,
                onPressed: _startPick,
              ),
              const SizedBox(height: 8),
              RetroButton(
                label: 'ANA MENÜ',
                backgroundColor: RetroColors.cream,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
