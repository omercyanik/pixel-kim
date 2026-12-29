import 'package:material_ui/material_ui.dart';
import '../theme/retro_theme.dart';
import 'pixel_art_illustrations.dart';
import 'retro_widgets.dart';

/// Full-screen Pass-and-Play privacy curtain that blocks the opponent's board
/// and secret card while handing the phone over.
class PrivacyCurtain extends StatelessWidget {
  final String playerName;
  final String headline;
  final String instruction;
  final Color accentColor;
  final VoidCallback onReady;
  final bool enableHaptics;

  const PrivacyCurtain({
    super.key,
    required this.playerName,
    required this.headline,
    required this.instruction,
    required this.accentColor,
    required this.onReady,
    this.enableHaptics = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: RetroColors.cream,
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            decoration: RetroTheme.pixelBox(
              color: RetroColors.creamLight,
              borderWidth: 2,
              shadowOffset: 3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: accentColor,
                    border: const Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: const ['Consolas', 'monospace'],
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: accentColor == RetroColors.terracotta
                          ? RetroColors.onAccent
                          : RetroColors.charcoal,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const PixelPassPlayIllustration(width: 150, height: 90),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: RetroTheme.pixelBox(
                          color: RetroColors.cream,
                          shadowOffset: 0,
                        ),
                        child: Text(
                          playerName.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.charcoal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        instruction,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: RetroColors.charcoalMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      RetroButton(
                        label: 'HAZIRIM • DEVAM ET',
                        icon: Icons.play_arrow,
                        backgroundColor: RetroColors.terracotta,
                        textColor: RetroColors.onAccent,
                        expand: true,
                        enableHaptics: enableHaptics,
                        onPressed: onReady,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
