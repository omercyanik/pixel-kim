import 'package:flutter/services.dart';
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

/// Daily Mystery ("Günün Gizemi") — Wordle-style daily solo challenge.
/// Every player gets the same secret character for the day, 5 auto-evaluated
/// EVET/HAYIR trait questions, a 🔥 streak counter, +50 Altın reward, and a
/// shareable emoji result card!
class DailyMysteryScreen extends StatefulWidget {
  final AppSettings settings;
  final PlayerStatsStore stats;
  final DateTime? nowOverride;

  const DailyMysteryScreen({
    super.key,
    required this.settings,
    required this.stats,
    this.nowOverride,
  });

  @override
  State<DailyMysteryScreen> createState() => _DailyMysteryScreenState();
}

class _DailyMysteryScreenState extends State<DailyMysteryScreen> {
  static const int _maxQuestions = 5;

  late final DateTime _today;
  late final int _dayNumber;
  late final CharacterSet _dailySet;
  late final Character _dailySecret;

  final Set<String> _eliminatedIds = {};
  final Set<String> _askedIds = {};
  final List<(String question, bool answer)> _log = [];
  bool _autoEliminate = true;
  bool _isGuessMode = false;
  bool _finished = false;
  bool _won = false;

  @override
  void initState() {
    super.initState();
    _today = widget.nowOverride ?? DateTime.now();
    final epoch = DateTime(2026, 1, 1);
    _dayNumber = _today.difference(epoch).inDays.abs() + 1;

    final sets = CharacterSetsData.allSets;
    _dailySet = sets[_dayNumber % sets.length];
    final chars = _dailySet.characters;
    _dailySecret = chars[(_dayNumber * 7) % chars.length];
  }

  Future<void> _openTraitQuestionPicker() async {
    if (_finished || _log.length >= _maxQuestions) return;

    final picked = await showModalBottomSheet<TraitQuestion>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) {
        final available = TraitEvaluator.allQuestions
            .where((q) => !_askedIds.contains(q.id))
            .toList();
        return Container(
          constraints: const BoxConstraints(maxHeight: 460),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: RetroColors.mustard,
                    border: Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'SORU SEÇ (${_log.length + 1}/$_maxQuestions)',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.charcoal,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: const Icon(
                          Icons.close,
                          size: 20,
                          color: RetroColors.charcoal,
                        ),
                      ),
                    ],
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
                        enableHaptics: widget.settings.hapticFeedback,
                        onPressed: () => Navigator.of(ctx).pop(q),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    final answer = picked.predicate(_dailySecret);
    setState(() {
      _askedIds.add(picked.id);
      _log.add((picked.text, answer));
      if (_autoEliminate) {
        for (final c in _dailySet.characters) {
          if (picked.predicate(c) != answer) {
            _eliminatedIds.add(c.id);
          }
        }
      }
      if (_log.length >= _maxQuestions) {
        _isGuessMode = true;
      }
    });
    RetroAudio.playSelect();
  }

  Future<void> _handleCardTap(Character c) async {
    if (_finished) return;
    if (_isGuessMode) {
      final ok = await showFinalGuessConfirmModal(context, character: c);
      if (!ok || !mounted) return;
      final isCorrect = c.id == _dailySecret.id;
      setState(() {
        _finished = true;
        _won = isCorrect;
        _isGuessMode = false;
      });
      widget.stats.recordDailyResult(
        date: _today,
        won: isCorrect,
        questionsUsed: _log.length,
      );
      if (isCorrect) {
        RetroAudio.playWin();
      } else {
        RetroAudio.playLose();
      }
      return;
    }

    setState(() {
      if (_eliminatedIds.contains(c.id)) {
        _eliminatedIds.remove(c.id);
      } else {
        _eliminatedIds.add(c.id);
      }
    });
  }

  String _buildShareText() {
    final emojis = _log.map((e) => e.$2 ? '🟩' : '🟥').join(' ');
    final badge = _won ? '⭐' : '💀';
    final status = _won
        ? '${_log.length}/$_maxQuestions SORUDA BİLDİM!'
        : 'BULAMADIM ($_maxQuestions/$_maxQuestions)';
    return 'PİKSEL KİM? Günün Gizemi #$_dayNumber 🔍\n'
        '$status 🔥 Seri: ${widget.stats.dailyStreak}\n'
        '$emojis $badge';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            RetroHandheldBar(rightText: 'GÜNÜN GİZEMİ #$_dayNumber'),
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: RetroColors.terracotta,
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
                  Expanded(
                    child: Text(
                      'GÜNÜN GİZEMİ • ${_dailySet.title}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.onAccent,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: RetroTheme.pixelBox(
                      color: RetroColors.mustard,
                      shadowOffset: 0,
                    ),
                    child: Text(
                      '🔥 ${widget.stats.dailyStreak}',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_finished)
              Expanded(child: _buildResultView())
            else ...[
              // Question slots + Auto-eliminate toggle
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: const BoxDecoration(
                  color: RetroColors.creamDark,
                  border: Border(
                    bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ...List.generate(_maxQuestions, (i) {
                          Color boxColor = RetroColors.creamLight;
                          String label = '${i + 1}';
                          if (i < _log.length) {
                            boxColor = _log[i].$2
                                ? RetroColors.mustard
                                : RetroColors.terracotta;
                            label = _log[i].$2 ? 'E' : 'H';
                          }
                          return Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: RetroTheme.pixelBox(
                              color: boxColor,
                              shadowOffset: 0,
                            ),
                            child: Center(
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontFamilyFallback: const [
                                    'Consolas',
                                    'monospace'
                                  ],
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: boxColor == RetroColors.terracotta
                                      ? RetroColors.onAccent
                                      : RetroColors.charcoal,
                                ),
                              ),
                            ),
                          );
                        }),
                        const Spacer(),
                        const Text(
                          'OTO-ELE',
                          style: TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 6),
                        RetroToggle(
                          value: _autoEliminate,
                          onChanged: (v) => setState(() => _autoEliminate = v),
                        ),
                      ],
                    ),
                    if (_log.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        color: RetroColors.charcoal,
                        child: Text(
                          'SON SORU: ${_log.last.$1} → ${_log.last.$2 ? "✓ EVET" : "✕ HAYIR"}',
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.mustard,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_isGuessMode)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  color: RetroColors.terracotta,
                  child: const Text(
                    'TAHMİN MODU: GÜNÜN GİZEMLİ KARAKTERİNE DOKUN!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.onAccent,
                    ),
                  ),
                ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _dailySet.characters.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (context, idx) {
                    final c = _dailySet.characters[idx];
                    final elim = _eliminatedIds.contains(c.id);
                    return CharacterCard(
                      key: ValueKey('daily_${c.id}'),
                      character: c,
                      isEliminated: elim,
                      isSelected: _isGuessMode && !elim,
                      enableHaptics: widget.settings.hapticFeedback,
                      onTap: () => _handleCardTap(c),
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
                        label: 'SORU SOR (${_maxQuestions - _log.length})',
                        icon: Icons.help_outline,
                        backgroundColor: RetroColors.mustard,
                        fontSize: 12,
                        enableHaptics: widget.settings.hapticFeedback,
                        onPressed: _log.length >= _maxQuestions
                            ? null
                            : _openTraitQuestionPicker,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RetroButton(
                        label: _isGuessMode ? 'İPTAL' : 'TAHMİN ET!',
                        icon: Icons.gps_fixed,
                        backgroundColor: RetroColors.terracotta,
                        textColor: RetroColors.onAccent,
                        fontSize: 12,
                        enableHaptics: widget.settings.hapticFeedback,
                        onPressed: () =>
                            setState(() => _isGuessMode = !_isGuessMode),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultView() {
    final shareText = _buildShareText();
    return Center(
      child: SingleChildScrollView(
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
                _won ? 'HARİKA! DOĞRU BİLDİN!' : 'BUGÜN OLMADI!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: const ['Consolas', 'monospace'],
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _won ? RetroColors.mustard : RetroColors.terracotta,
                  shadows: const [
                    Shadow(color: RetroColors.charcoal, offset: Offset(2, 2)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: RetroTheme.pixelBox(
                  color: RetroColors.cream,
                  shadowOffset: 2,
                ),
                child: PixelAvatar(character: _dailySecret, size: 96),
              ),
              const SizedBox(height: 10),
              Text(
                _dailySecret.name,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: RetroTheme.pixelBox(
                  color: RetroColors.cream,
                  shadowOffset: 0,
                ),
                child: Text(
                  shareText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    height: 1.5,
                  ),
                ),
              ),
              if (_won) ...[
                const SizedBox(height: 10),
                const Text(
                  '+50 ALTIN KAZANDIN! 🪙',
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.terracotta,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              RetroButton(
                label: 'SONUCU KOPYALA (PAYLAŞ)',
                icon: Icons.share,
                backgroundColor: RetroColors.mustard,
                expand: true,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: shareText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: RetroColors.charcoal,
                      content: Text(
                        'PAYLAŞIM KARTI KOPYALANDI!',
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
