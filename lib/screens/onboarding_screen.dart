import 'package:material_ui/material_ui.dart';
import '../state/app_settings.dart';
import '../state/custom_sets_store.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_art_illustrations.dart';
import '../widgets/retro_modals.dart';
import '../widgets/retro_widgets.dart';
import 'home_screen.dart';

/// 01. ONBOARDING SCREEN (3-step Pass & Play intro)
class OnboardingScreen extends StatefulWidget {
  final AppSettings settings;
  final CustomSetsStore? customSets;
  final PlayerStatsStore? stats;

  const OnboardingScreen({
    super.key,
    required this.settings,
    this.customSets,
    this.stats,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _pageIndex = 0;

  static const _pages = [
    (
      title: 'PİKSEL KİM?\'E\nHOŞ GELDİN!',
      subtitle: 'ARKADAŞINLA TEK TELEFONDAN OYNA!\nBİRBİRİNİZİN GİZLİ KARAKTERİNİ BULUN!',
      kind: 'pass',
    ),
    (
      title: 'EVET / HAYIR\nSORULARI SOR!',
      subtitle: 'SIRAYLA İPUÇLARI TOPLA,\nUYMAYAN KARTLARI 3D ÇEVİRİP ELE!',
      kind: 'detective',
    ),
    (
      title: 'SON TAHMİNİ YAP\nVE KAZAN!',
      subtitle: '16 FARKLI TEMA, 384 PİKSEL KARAKTER!\nKİM OLDUĞUNU İLK SEN BUL!',
      kind: 'crown',
    ),
  ];

  void _finish() {
    widget.settings.completeOnboarding();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          settings: widget.settings,
          customSets: widget.customSets,
          stats: widget.stats,
        ),
      ),
    );
  }

  void _next() {
    if (_pageIndex < _pages.length - 1) {
      setState(() => _pageIndex++);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_pageIndex];

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const RetroHandheldBar(rightText: '12:00'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      page.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 130,
                      child: Center(
                        child: page.kind == 'pass'
                            ? const PixelPassPlayIllustration(
                                width: 180,
                                height: 110,
                              )
                            : page.kind == 'detective'
                                ? const PixelDetectiveMascot(size: 120)
                                : const PixelCrownIllustration(size: 112),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      page.subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: RetroColors.charcoal,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 26),
                    // Square pixel dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_pages.length, (i) {
                        final active = i == _pageIndex;
                        return Container(
                          width: 12,
                          height: 12,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: active
                                ? RetroColors.terracotta
                                : RetroColors.creamLight,
                            border: Border.all(
                              color: RetroColors.charcoal,
                              width: 2,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 26),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: RetroButton(
                        label: _pageIndex == _pages.length - 1 ? 'BAŞLA' : 'İLERİ',
                        icon: Icons.play_arrow,
                        backgroundColor: RetroColors.mustard,
                        textColor: RetroColors.charcoal,
                        expand: true,
                        fontSize: 15,
                        enableHaptics: widget.settings.hapticFeedback,
                        onPressed: _next,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: _finish,
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Text(
                          'ATLA',
                          style: TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.charcoalMuted,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            GestureDetector(
              onTap: () => showHowToPlayModal(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  color: RetroColors.creamDark,
                  border: Border(
                    top: BorderSide(color: RetroColors.charcoal, width: 2),
                  ),
                ),
                child: const Text(
                  'PASS-AND-PLAY KURALLARI',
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
          ],
        ),
      ),
    );
  }
}
