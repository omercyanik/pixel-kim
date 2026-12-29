import 'package:material_ui/material_ui.dart';
import '../state/app_settings.dart';
import '../theme/retro_theme.dart';
import '../widgets/retro_modals.dart';
import '../widgets/retro_widgets.dart';

/// 03. SETTINGS SCREEN ('AYARLAR')
class SettingsScreen extends StatelessWidget {
  final AppSettings settings;

  const SettingsScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: RetroColors.cream,
          body: SafeArea(
            child: Column(
              children: [
                const RetroHandheldBar(rightText: 'AYARLAR'),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    color: RetroColors.creamDark,
                    border: Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: const Text(
                    'AYARLAR',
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
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _ToggleRow(
                        icon: Icons.volume_up,
                        label: 'SES EFEKTLERİ (8-BİT)',
                        value: settings.soundEffects,
                        onChanged: settings.setSoundEffects,
                      ),
                      const SizedBox(height: 10),
                      _ToggleRow(
                        icon: Icons.music_note,
                        label: 'MÜZİK',
                        value: settings.music,
                        onChanged: settings.setMusic,
                      ),
                      const SizedBox(height: 10),
                      _ToggleRow(
                        icon: Icons.vibration,
                        label: 'TİTREŞİM (HAPTIC)',
                        value: settings.hapticFeedback,
                        onChanged: settings.setHapticFeedback,
                      ),
                      const SizedBox(height: 10),
                      _ActionRow(
                        icon: Icons.language,
                        label: 'DİL: ${settings.language}',
                        trailing: const Icon(
                          Icons.unfold_more,
                          size: 18,
                          color: RetroColors.charcoal,
                        ),
                        onTap: () {
                          settings.setLanguage(
                            settings.language == 'TÜRKÇE' ? 'ENGLISH' : 'TÜRKÇE',
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      _ActionRow(
                        icon: Icons.shopping_cart_checkout,
                        label: settings.isProUnlocked
                            ? 'PRO ÜYELİK AKTİF ✓'
                            : 'SATIN ALIMLARI GERİ YÜKLE',
                        onTap: () {
                          settings.unlockPro();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: RetroColors.charcoal,
                              content: Text(
                                'SATIN ALIMLAR GERİ YÜKLENDİ (PRO AKTİF).',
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
                      _ActionRow(
                        icon: Icons.help_outline,
                        label: 'NASIL OYNANIR?',
                        onTap: () => showHowToPlayModal(context),
                      ),
                      const SizedBox(height: 10),
                      _ActionRow(
                        icon: Icons.info_outline,
                        label: 'HAKKINDA / PİKSEL KİM? v1.0',
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              backgroundColor: Colors.transparent,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.zero,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: RetroTheme.pixelBox(
                                  color: RetroColors.creamLight,
                                  shadowOffset: 3,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'PİKSEL KİM? v1.0',
                                      style: TextStyle(
                                        fontFamily: 'Courier',
                                        fontFamilyFallback: [
                                          'Consolas',
                                          'monospace'
                                        ],
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Tek telefonda ve 2 telefonda retro pixel-art tahmin oyunu.\n16 temalı set (384 karakter) + 32x32 özel set oluşturucu.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Courier',
                                        fontFamilyFallback: [
                                          'Consolas',
                                          'monospace'
                                        ],
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    RetroButton(
                                      label: 'TAMAM',
                                      backgroundColor: RetroColors.mustard,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      RetroButton(
                        label: 'ANA MENÜYE DÖN',
                        icon: Icons.arrow_left,
                        backgroundColor: RetroColors.terracotta,
                        textColor: RetroColors.onAccent,
                        expand: true,
                        fontSize: 14,
                        enableHaptics: settings.hapticFeedback,
                        onPressed: () => Navigator.of(context).pop(),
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

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: RetroTheme.pixelBox(
        color: RetroColors.creamLight,
        shadowOffset: 2,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: RetroColors.charcoal),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontFamilyFallback: ['Consolas', 'monospace'],
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: RetroColors.charcoal,
              ),
            ),
          ),
          RetroToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: RetroTheme.pixelBox(
          color: RetroColors.creamLight,
          shadowOffset: 2,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: RetroColors.charcoal),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontFamilyFallback: ['Consolas', 'monospace'],
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: RetroColors.charcoal,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
