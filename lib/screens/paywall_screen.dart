import 'package:material_ui/material_ui.dart';
import '../data/character_sets.dart';
import '../state/app_settings.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_art_illustrations.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_widgets.dart';

/// 02. PAYWALL SCREEN ('PRO'YU AÇ')
class PaywallScreen extends StatelessWidget {
  final AppSettings settings;

  const PaywallScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final setCount = CharacterSetsData.allSets.length;
    final totalChars = CharacterSetsData.totalCharacterCount;
    final proSets = CharacterSetsData.allSets.where((s) => s.isPro).toList();
    final samples = [
      for (final s in proSets) ...s.characters.take(2),
    ].take(18).toList();

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const RetroHandheldBar(rightText: 'PRO'),
            // Header banner
            Container(
              width: double.infinity,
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
                  const Expanded(
                    child: Text(
                      "PRO'YU AÇ",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 18,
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const PixelCrownIllustration(size: 84),
                    const SizedBox(height: 14),
                    Text(
                      'TÜM $totalChars KARAKTERİ AÇ!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // 6x3 Portrait sample grid with pixel padlock on slot 10
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.creamLight,
                        shadowOffset: 2,
                      ),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: samples.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                        ),
                        itemBuilder: (context, idx) {
                          if (idx == 10) {
                            return Container(
                              decoration: RetroTheme.pixelBox(
                                color: RetroColors.cream,
                                shadowOffset: 0,
                              ),
                              child: const Center(
                                child: PixelLockIcon(size: 26),
                              ),
                            );
                          }
                          return Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: RetroColors.charcoal,
                                width: 1.5,
                              ),
                            ),
                            child: PixelAvatar(character: samples[idx], size: 42),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '$setCount TEMALI SET • $totalChars KARAKTER AÇIK!\nREKLAMSIZ • SINIRSIZ OYUN\nÖZEL TEMALAR & SETLER',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: RetroColors.charcoal,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    RetroButton(
                      label: settings.isProUnlocked
                          ? 'PRO AKTİF ✓'
                          : "PRO'YU AÇ • ₺49,99",
                      icon: Icons.workspace_premium,
                      backgroundColor: RetroColors.mustard,
                      textColor: RetroColors.charcoal,
                      expand: true,
                      fontSize: 15,
                      enableHaptics: settings.hapticFeedback,
                      onPressed: () {
                        settings.unlockPro();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: RetroColors.charcoal,
                            content: Text(
                              'PRO AÇILDI! TÜM $setCount SET ($totalChars KARAKTER) AKTİF.',
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                fontWeight: FontWeight.w900,
                                color: RetroColors.mustard,
                              ),
                            ),
                          ),
                        );
                        Navigator.of(context).pop(true);
                      },
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        settings.unlockPro();
                        Navigator.of(context).pop(true);
                      },
                      child: const Text(
                        'SATIN ALIMLARI GERİ YÜKLE • KOŞULLAR & GİZLİLİK',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: RetroColors.charcoalMuted,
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
    );
  }
}
