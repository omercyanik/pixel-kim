import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../state/app_settings.dart';
import '../state/custom_sets_store.dart';
import '../state/player_stats_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_art_illustrations.dart';
import '../widgets/retro_widgets.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// 01. SPLASH SCREEN
class SplashScreen extends StatefulWidget {
  final AppSettings settings;
  final CustomSetsStore? customSets;
  final PlayerStatsStore? stats;

  const SplashScreen({
    super.key,
    required this.settings,
    this.customSets,
    this.stats,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const int _totalSegments = 14;
  int _filledSegments = 0;
  Timer? _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 95), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _filledSegments++;
      });
      if (_filledSegments >= _totalSegments) {
        t.cancel();
        Future.delayed(const Duration(milliseconds: 220), _goNext);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    final next = widget.settings.onboardingCompleted
        ? HomeScreen(
            settings: widget.settings,
            customSets: widget.customSets,
            stats: widget.stats,
          )
        : OnboardingScreen(
            settings: widget.settings,
            customSets: widget.customSets,
            stats: widget.stats,
          );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pct = ((_filledSegments / _totalSegments) * 100).clamp(0, 100).round();

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _goNext,
          child: Column(
            children: [
              const RetroHandheldBar(rightText: '12:00'),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Bold retro stacked logo
                      const Text(
                        'PİKSEL',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.terracotta,
                          height: 0.95,
                          letterSpacing: 3,
                          shadows: [
                            Shadow(
                              color: RetroColors.charcoal,
                              offset: Offset(3, 3),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'KİM?',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 46,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.mustard,
                          height: 0.95,
                          letterSpacing: 3,
                          shadows: [
                            Shadow(
                              color: RetroColors.charcoal,
                              offset: Offset(3, 3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const PixelDetectiveMascot(size: 128),
                      const SizedBox(height: 18),
                      const Text(
                        'PİKSEL-ART TAHMİN OYUNU',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'YÜKLENİYOR...',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Segmented pixel progress bar
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Container(
                          height: 24,
                          padding: const EdgeInsets.all(3),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.creamLight,
                            shadowOffset: 2,
                          ),
                          child: Row(
                            children: List.generate(_totalSegments, (i) {
                              final filled = i < _filledSegments;
                              final segColor = i < 7
                                  ? RetroColors.terracotta
                                  : RetroColors.mustard;
                              return Expanded(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1),
                                  color: filled
                                      ? segColor
                                      : RetroColors.creamDark,
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$pct%',
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  color: RetroColors.mustard,
                  border: Border(
                    top: BorderSide(color: RetroColors.charcoal, width: 2),
                  ),
                ),
                child: const Text(
                  'BAŞLAMAK İÇİN DOKUN • PASS-AND-PLAY',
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
      ),
    );
  }
}
