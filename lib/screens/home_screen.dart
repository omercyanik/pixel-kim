import 'package:material_ui/material_ui.dart';
import '../data/character_sets.dart';
import '../models/character.dart';
import '../state/app_settings.dart';
import '../state/custom_sets_store.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_art_illustrations.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_modals.dart';
import '../widgets/retro_widgets.dart';
import 'custom_set_creator_screen.dart';
import 'daily_mystery_screen.dart';
import 'paywall_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';
import 'solo_bot_screen.dart';
import 'stats_screen.dart';

enum _HomeFilter {
  all,
  free,
  custom,
  screen,
  sports,
  culture,
}

/// Home Screen: Set selection with category filters + Custom Set Creator (32x32 pixel-art)
class HomeScreen extends StatefulWidget {
  final AppSettings settings;
  final CustomSetsStore? customSets;
  final PlayerStatsStore? stats;

  const HomeScreen({
    super.key,
    required this.settings,
    this.customSets,
    this.stats,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _HomeFilter _selectedFilter = _HomeFilter.all;
  late final CustomSetsStore _customStore;
  late final PlayerStatsStore _statsStore;
  bool _ownsStore = false;
  bool _ownsStats = false;

  @override
  void initState() {
    super.initState();
    if (widget.customSets != null) {
      _customStore = widget.customSets!;
    } else {
      _customStore = CustomSetsStore();
      _ownsStore = true;
    }
    if (widget.stats != null) {
      _statsStore = widget.stats!;
    } else {
      _statsStore = PlayerStatsStore();
      _ownsStats = true;
    }
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _customStore.dispose();
    }
    if (_ownsStats) {
      _statsStore.dispose();
    }
    super.dispose();
  }

  List<CharacterSet> get _allAvailableSets => [
        ..._customStore.characterSets,
        ...CharacterSetsData.allSets,
      ];

  List<CharacterSet> get _filteredSets {
    final all = _allAvailableSets;
    switch (_selectedFilter) {
      case _HomeFilter.all:
        return all;
      case _HomeFilter.free:
        return all.where((s) => !s.isPro).toList();
      case _HomeFilter.custom:
        return _customStore.characterSets;
      case _HomeFilter.screen:
        return all.where((s) => s.category == SetCategory.screen).toList();
      case _HomeFilter.sports:
        return all.where((s) => s.category == SetCategory.sports).toList();
      case _HomeFilter.culture:
        return all.where((s) => s.category == SetCategory.culture).toList();
    }
  }

  String _filterLabel(_HomeFilter f) {
    switch (f) {
      case _HomeFilter.all:
        return 'TÜMÜ';
      case _HomeFilter.free:
        return 'ÜCRETSİZ';
      case _HomeFilter.custom:
        return 'ÖZEL';
      case _HomeFilter.screen:
        return 'EKRAN';
      case _HomeFilter.sports:
        return 'SPOR';
      case _HomeFilter.culture:
        return 'KÜLTÜR';
    }
  }

  Future<void> _openCustomCreator() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CustomSetCreatorScreen(
          store: _customStore,
          settings: widget.settings,
        ),
      ),
    );
  }

  bool _isSetLocked(CharacterSet set) =>
      set.isPro &&
      !widget.settings.isProUnlocked &&
      !_statsStore.isSetUnlockedWithCoins(set.id);

  Future<void> _openSet(BuildContext context, CharacterSet set) async {
    if (_isSetLocked(set)) {
      if (_statsStore.coins >= PlayerStatsStore.setUnlockCost) {
        final unlockWithCoins = await showDialog<bool>(
          context: context,
          barrierColor: const Color(0xAA1F2421),
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: RetroTheme.pixelBox(
                color: RetroColors.creamLight,
                shadowOffset: 3,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    set.title,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'BU SETİ 150 ALTIN İLE KALICI AÇABİLİR VEYA PRO\'YA GEÇEBİLİRSİN!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  RetroButton(
                    label: '🪙 150 ALTINLA AÇ',
                    backgroundColor: RetroColors.mustard,
                    expand: true,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                  const SizedBox(height: 8),
                  RetroButton(
                    label: "PRO'YU İNCELE",
                    backgroundColor: RetroColors.cream,
                    expand: true,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ],
              ),
            ),
          ),
        );
        if (unlockWithCoins == true) {
          _statsStore.unlockSetWithCoins(set.id);
        } else if (unlockWithCoins == false && context.mounted) {
          final unlocked = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => PaywallScreen(settings: widget.settings),
            ),
          );
          if (unlocked != true || !context.mounted) return;
        } else {
          return;
        }
      } else {
        final unlocked = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PaywallScreen(settings: widget.settings),
          ),
        );
        if (unlocked != true || !context.mounted) return;
      }
    }

    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SetupScreen(
          characterSet: set,
          settings: widget.settings,
          stats: _statsStore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final setCount = CharacterSetsData.allSets.length;
    final totalChars = CharacterSetsData.totalCharacterCount;

    return AnimatedBuilder(
      animation: Listenable.merge([widget.settings, _customStore, _statsStore]),
      builder: (context, _) {
        final visibleSets = _filteredSets;

        return Scaffold(
          backgroundColor: RetroColors.cream,
          body: SafeArea(
            child: Column(
              children: [
                RetroHandheldBar(rightText: '$setCount SET • $totalChars KART'),
                // Top Header Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: RetroColors.creamDark,
                    border: Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'PİKSEL KİM?',
                          style: TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.terracotta,
                            shadows: [
                              Shadow(
                                color: RetroColors.charcoal,
                                offset: Offset(2, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: RetroTheme.pixelBox(
                          color: RetroColors.mustard,
                          shadowOffset: 2,
                        ),
                        child: Text(
                          '🪙 ${_statsStore.coins}',
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.charcoal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _HeaderIconButton(
                        icon: Icons.help_outline,
                        onTap: () => showHowToPlayModal(context),
                      ),
                      const SizedBox(width: 8),
                      _HeaderIconButton(
                        icon: Icons.settings,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  SettingsScreen(settings: widget.settings),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Pro Banner (if not yet unlocked)
                if (!widget.settings.isProUnlocked)
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              PaywallScreen(settings: widget.settings),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.mustard,
                        shadowOffset: 2,
                      ),
                      child: Row(
                        children: [
                          const PixelCrownIllustration(size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "PRO'YU AÇ • TÜM $setCount SET",
                                  style: const TextStyle(
                                    fontFamily: 'Courier',
                                    fontFamilyFallback: ['Consolas', 'monospace'],
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: RetroColors.charcoal,
                                  ),
                                ),
                                Text(
                                  '$totalChars PİKSEL KARAKTER • REKLAMSIZ',
                                  style: const TextStyle(
                                    fontFamily: 'Courier',
                                    fontFamilyFallback: ['Consolas', 'monospace'],
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: RetroColors.charcoal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward,
                            size: 18,
                            color: RetroColors.charcoal,
                          ),
                        ],
                      ),
                    ),
                  ),
                // Solo & Retention Modes Strip (Daily Mystery, Smart Bot, Stats)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: RetroButton(
                          label: '🔥 GÜNÜN GİZEMİ',
                          backgroundColor: RetroColors.terracotta,
                          textColor: RetroColors.onAccent,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 9,
                          ),
                          enableHaptics: widget.settings.hapticFeedback,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DailyMysteryScreen(
                                  settings: widget.settings,
                                  stats: _statsStore,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: RetroButton(
                          label: '🤖 BOTA KARŞI',
                          backgroundColor: RetroColors.mustard,
                          textColor: RetroColors.charcoal,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 9,
                          ),
                          enableHaptics: widget.settings.hapticFeedback,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SoloBotScreen(
                                  settings: widget.settings,
                                  stats: _statsStore,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      RetroButton(
                        label: '🏆 KARNE',
                        backgroundColor: RetroColors.creamLight,
                        textColor: RetroColors.charcoal,
                        fontSize: 10,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 9,
                        ),
                        enableHaptics: widget.settings.hapticFeedback,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StatsScreen(stats: _statsStore),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Custom Set Creator CTA Button ("Kendi Setini Yap")
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: RetroButton(
                    label: '+ KENDİ SETİNİ YAP (FOTOĞRAFTAN 32×32)',
                    icon: Icons.add_photo_alternate,
                    backgroundColor: RetroColors.creamLight,
                    textColor: RetroColors.charcoal,
                    expand: true,
                    fontSize: 11,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    enableHaptics: widget.settings.hapticFeedback,
                    onPressed: _openCustomCreator,
                  ),
                ),
                // Category Filter Bar (sharp pixel tabs, zero borderRadius)
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                    itemCount: _HomeFilter.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final filter = _HomeFilter.values[index];
                      final selected = _selectedFilter == filter;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedFilter = filter),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: RetroTheme.pixelBox(
                            color: selected
                                ? RetroColors.mustard
                                : RetroColors.creamLight,
                            borderColor: RetroColors.charcoal,
                            shadowOffset: selected ? 0 : 2,
                          ),
                          child: Center(
                            child: Text(
                              _filterLabel(filter),
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                fontFamilyFallback: ['Consolas', 'monospace'],
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: RetroColors.charcoal,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Section Title
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'SET SEÇ (${visibleSets.length} SET • HER BİRİ 24 KART):',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ),
                ),
                // Set List
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    itemCount: visibleSets.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final set = visibleSets[index];
                      final locked = _isSetLocked(set);
                      return _CharacterSetCard(
                        characterSet: set,
                        isLocked: locked,
                        onTap: () => _openSet(context, set),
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
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: RetroTheme.pixelBox(
          color: RetroColors.creamLight,
          shadowOffset: 2,
        ),
        child: Icon(icon, size: 20, color: RetroColors.charcoal),
      ),
    );
  }
}

class _CharacterSetCard extends StatelessWidget {
  final CharacterSet characterSet;
  final bool isLocked;
  final VoidCallback onTap;

  const _CharacterSetCard({
    required this.characterSet,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final previews = characterSet.characters.take(4).toList();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: RetroTheme.pixelBox(
          color: RetroColors.creamLight,
          shadowOffset: 3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isLocked ? RetroColors.creamDark : characterSet.badgeColor,
                border: const Border(
                  bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      characterSet.title,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: const ['Consolas', 'monospace'],
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: !isLocked &&
                                characterSet.badgeColor == RetroColors.terracotta
                            ? RetroColors.onAccent
                            : RetroColors.charcoal,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: RetroTheme.pixelBox(
                      color: isLocked ? RetroColors.mustard : RetroColors.creamLight,
                      shadowOffset: 0,
                    ),
                    child: Text(
                      isLocked ? 'PRO KİLİTLİ' : '24 KART',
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
            ),
            // Card Body
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    characterSet.subtitle,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: RetroColors.charcoalMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ...previews.map(
                        (char) => Container(
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: RetroColors.charcoal,
                              width: 2,
                            ),
                          ),
                          child: PixelAvatar(character: char, size: 44),
                        ),
                      ),
                      const Spacer(),
                      if (isLocked)
                        const PixelLockIcon(size: 32)
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.terracotta,
                            shadowOffset: 2,
                          ),
                          child: const Text(
                            'OYNA ▶',
                            style: TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: RetroColors.onAccent,
                            ),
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
    );
  }
}
