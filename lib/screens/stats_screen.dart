import 'package:material_ui/material_ui.dart';
import '../data/character_sets.dart';
import '../models/character.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_widgets.dart';

/// Stats & Rivalry Scoreboard ("Rekabet Karnesi").
class StatsScreen extends StatelessWidget {
  final PlayerStatsStore stats;

  const StatsScreen({super.key, required this.stats});

  Character? _findCharById(String? id) {
    if (id == null) return null;
    for (final set in CharacterSetsData.allSets) {
      for (final c in set.characters) {
        if (c.id == id) return c;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: stats,
      builder: (context, _) {
        final fav = _findCharById(stats.favoriteCharacterId);
        final rivalries = stats.rivalries;

        return Scaffold(
          backgroundColor: RetroColors.cream,
          body: SafeArea(
            child: Column(
              children: [
                const RetroHandheldBar(rightText: '🏆 REKABET KARNESİ'),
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
                          '🏆 REKABET KARNESİ',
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
                      // 2x2 Summary KPI Grid
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: 'ALTIN BAKİYE',
                              value: '🪙 ${stats.coins}',
                              color: RetroColors.mustard,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'GÜNLÜK SERİ',
                              value: '🔥 ${stats.dailyStreak}',
                              color: RetroColors.terracotta,
                              lightText: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: 'TOPLAM OYUN',
                              value: '${stats.totalGames}',
                              color: RetroColors.creamLight,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'EN HIZLI BİLMEN',
                              value: stats.fastestWinQuestions == 0
                                  ? '-'
                                  : '${stats.fastestWinQuestions} SORU',
                              color: RetroColors.creamLight,
                            ),
                          ),
                        ],
                      ),
                      if (fav != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.creamLight,
                            shadowOffset: 2,
                          ),
                          child: Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: RetroColors.charcoal,
                                    width: 2,
                                  ),
                                ),
                                child: PixelAvatar(character: fav, size: 56),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'EN ÇOK SEÇİLEN KARAKTER',
                                      style: TextStyle(
                                        fontFamily: 'Courier',
                                        fontFamilyFallback: [
                                          'Consolas',
                                          'monospace'
                                        ],
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: RetroColors.charcoalMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      fav.name,
                                      style: const TextStyle(
                                        fontFamily: 'Courier',
                                        fontFamilyFallback: [
                                          'Consolas',
                                          'monospace'
                                        ],
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      const Text(
                        'İKİLİ REKABET TABLOSU:',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (rivalries.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.creamLight,
                            shadowOffset: 2,
                          ),
                          child: const Text(
                            'HENÜZ 2 KİŞİLİK MAÇ KAYDI YOK.\nBİR EL OYNA VE REKABETİ BAŞLAT!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: RetroColors.charcoalMuted,
                            ),
                          ),
                        )
                      else
                        ...rivalries.map(
                          (r) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: RetroTheme.pixelBox(
                              color: RetroColors.creamLight,
                              shadowOffset: 2,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.player1,
                                    style: const TextStyle(
                                      fontFamily: 'Courier',
                                      fontFamilyFallback: [
                                        'Consolas',
                                        'monospace'
                                      ],
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: RetroTheme.pixelBox(
                                    color: RetroColors.mustard,
                                    shadowOffset: 0,
                                  ),
                                  child: Text(
                                    '${r.p1Wins} - ${r.p2Wins}',
                                    style: const TextStyle(
                                      fontFamily: 'Courier',
                                      fontFamilyFallback: [
                                        'Consolas',
                                        'monospace'
                                      ],
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    r.player2,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontFamily: 'Courier',
                                      fontFamilyFallback: [
                                        'Consolas',
                                        'monospace'
                                      ],
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool lightText;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = lightText ? RetroColors.onAccent : RetroColors.charcoal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: RetroTheme.pixelBox(color: color, shadowOffset: 2),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: const ['Consolas', 'monospace'],
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: const ['Consolas', 'monospace'],
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
