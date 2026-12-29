import 'package:material_ui/material_ui.dart';
import '../models/character.dart';
import '../state/app_settings.dart';
import '../state/game_controller.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_art_illustrations.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_widgets.dart';
import 'game_screen.dart';
import 'online_lobby_screen.dart';
import 'settings_screen.dart';

/// 01. PLAYER SETUP SCREEN ('OYUNCU AYARLARI')
class SetupScreen extends StatefulWidget {
  final CharacterSet characterSet;
  final AppSettings settings;
  final PlayerStatsStore? stats;

  const SetupScreen({
    super.key,
    required this.characterSet,
    required this.settings,
    this.stats,
  });

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _p1Controller = TextEditingController(text: 'OYUNCU 1');
  final _p2Controller = TextEditingController(text: 'OYUNCU 2');
  int _bestOfRounds = 3;
  GameMode _gameMode = GameMode.classic;

  String _modeLabel(GameMode m) {
    switch (m) {
      case GameMode.classic:
        return 'KLASİK';
      case GameMode.blitz15:
        return 'BLİTZ 15SN';
      case GameMode.fiveQuestions:
        return '5 SORU';
      case GameMode.bluff:
        return 'BLÖF (1 YALAN)';
    }
  }

  @override
  void dispose() {
    _p1Controller.dispose();
    _p2Controller.dispose();
    super.dispose();
  }

  void _startGame() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          characterSet: widget.characterSet,
          player1Name: _p1Controller.text,
          player2Name: _p2Controller.text,
          bestOfRounds: _bestOfRounds,
          gameMode: _gameMode,
          settings: widget.settings,
          stats: widget.stats,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p1Avatar = widget.characterSet.characters[0];
    final p2Avatar = widget.characterSet.characters[1];

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            RetroHandheldBar(rightText: widget.characterSet.title),
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: RetroColors.creamDark,
                border: Border(
                  bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(5),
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
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'OYUNCU AYARLARI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SettingsScreen(settings: widget.settings),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.creamLight,
                        shadowOffset: 0,
                      ),
                      child: const Icon(
                        Icons.settings,
                        size: 16,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    // Mode Switch: Single Phone vs 2 Phones (Supabase Room Code)
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: RetroTheme.pixelBox(
                              color: RetroColors.mustard,
                              shadowOffset: 0,
                            ),
                            child: const Text(
                              'TEK TELEFON',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Courier',
                                fontFamilyFallback: ['Consolas', 'monospace'],
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: RetroColors.charcoal,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => OnlineLobbyScreen(
                                    characterSet: widget.characterSet,
                                    settings: widget.settings,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: RetroTheme.pixelBox(
                                color: RetroColors.creamLight,
                                shadowOffset: 2,
                              ),
                              child: const Text(
                                '2 TELEFON (ODA)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontFamilyFallback: ['Consolas', 'monospace'],
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: RetroColors.charcoal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Player 1 input
                    _PlayerNameRow(
                      label: 'OYUNCU 1',
                      controller: _p1Controller,
                      previewCharacter: p1Avatar,
                    ),
                    const SizedBox(height: 14),
                    // Player 2 input
                    _PlayerNameRow(
                      label: 'OYUNCU 2',
                      controller: _p2Controller,
                      previewCharacter: p2Avatar,
                    ),
                    const SizedBox(height: 18),
                    // Round Selector (1 / 3 / 5)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.creamLight,
                        shadowOffset: 2,
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'TUR SAYISI / ROUND SELECTOR',
                            style: TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: RetroColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [1, 3, 5].map((rounds) {
                              final selected = _bestOfRounds == rounds;
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: GestureDetector(
                                  onTap: () => setState(() => _bestOfRounds = rounds),
                                  child: Container(
                                    width: 66,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    decoration: RetroTheme.pixelBox(
                                      color: selected
                                          ? RetroColors.mustard
                                          : RetroColors.cream,
                                      shadowOffset: selected ? 0 : 2,
                                    ),
                                    child: Text(
                                      '$rounds',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Courier',
                                        fontFamilyFallback: [
                                          'Consolas',
                                          'monospace'
                                        ],
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: RetroColors.charcoal,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '$_bestOfRounds TUR (BEST OF $_bestOfRounds)',
                            style: const TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: RetroColors.charcoalMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Special Game Mode Selector (Classic, Blitz 15s, 5 Questions, Bluff)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.creamLight,
                        shadowOffset: 2,
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'OYUN MODU (ÖZEL KURALLAR)',
                            style: TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: RetroColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: GameMode.values.map((m) {
                              final sel = _gameMode == m;
                              return GestureDetector(
                                onTap: () => setState(() => _gameMode = m),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: RetroTheme.pixelBox(
                                    color: sel
                                        ? RetroColors.mustard
                                        : RetroColors.cream,
                                    shadowOffset: sel ? 0 : 2,
                                  ),
                                  child: Text(
                                    _modeLabel(m),
                                    style: const TextStyle(
                                      fontFamily: 'Courier',
                                      fontFamilyFallback: [
                                        'Consolas',
                                        'monospace'
                                      ],
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: RetroColors.charcoal,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const PixelPassPlayIllustration(width: 150, height: 90),
                    const SizedBox(height: 20),
                    RetroButton(
                      label: 'OYUNA BAŞLA',
                      icon: Icons.play_arrow,
                      backgroundColor: RetroColors.terracotta,
                      textColor: RetroColors.onAccent,
                      expand: true,
                      fontSize: 16,
                      enableHaptics: widget.settings.hapticFeedback,
                      onPressed: _startGame,
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(
                color: RetroColors.creamDark,
                border: Border(
                  top: BorderSide(color: RetroColors.charcoal, width: 2),
                ),
              ),
              child: const Text(
                'PASS-AND-PLAY MODU • TUR SEÇİMİ',
                textAlign: TextAlign.center,
                style: TextStyle(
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
    );
  }
}

class _PlayerNameRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final Character previewCharacter;

  const _PlayerNameRow({
    required this.label,
    required this.controller,
    required this.previewCharacter,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: RetroTheme.pixelBox(
            color: RetroColors.creamLight,
            shadowOffset: 2,
          ),
          padding: const EdgeInsets.all(3),
          child: PixelAvatar(character: previewCharacter, size: 52),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: RetroColors.charcoal,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 14,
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
}
