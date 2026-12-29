import 'package:material_ui/material_ui.dart';
import '../models/character.dart';
import '../theme/retro_theme.dart';
import 'pixel_avatar.dart';
import 'retro_widgets.dart';

/// 02. HOW TO PLAY MODAL ('NASIL OYNANIR?')
Future<void> showHowToPlayModal(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xAA1F2421),
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            decoration: RetroTheme.pixelBox(
              color: RetroColors.cream,
              borderWidth: 2,
              shadowOffset: 3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mustard Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  decoration: const BoxDecoration(
                    color: RetroColors.mustard,
                    border: Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '? ?  NASIL OYNANIR?  ? ?',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _HowToStepCard(
                        number: '01',
                        icon: Icons.help_outline,
                        title: 'GİZLİ KART SEÇ',
                        description: 'Bir karakter seç ve rakibinden gizli tut.',
                      ),
                      const SizedBox(height: 8),
                      _HowToStepCard(
                        number: '02',
                        icon: Icons.chat_bubble_outline,
                        title: 'EVET/HAYIR SORULARI',
                        description: 'Sırayla sorular sorarak ipuçları topla.',
                      ),
                      const SizedBox(height: 8),
                      _HowToStepCard(
                        number: '03',
                        icon: Icons.close,
                        title: 'KARTLARI ELE',
                        description: 'Uymayan karakterlere dokunup kartları kapat.',
                      ),
                      const SizedBox(height: 8),
                      _HowToStepCard(
                        number: '04',
                        icon: Icons.star,
                        title: 'SON TAHMİN',
                        description: 'Gizemli kişiyi doğru tahmin et ve turu kazan!',
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: RetroButton(
                              label: 'ANLADIM! • OYNA',
                              backgroundColor: RetroColors.terracotta,
                              textColor: RetroColors.onAccent,
                              fontSize: 12,
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 1,
                            child: RetroButton(
                              label: 'KAPAT',
                              backgroundColor: RetroColors.creamLight,
                              textColor: RetroColors.charcoal,
                              fontSize: 12,
                              onPressed: () => Navigator.of(ctx).pop(),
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
        ),
      );
    },
  );
}

class _HowToStepCard extends StatelessWidget {
  final String number;
  final IconData icon;
  final String title;
  final String description;

  const _HowToStepCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: RetroTheme.pixelBox(
        color: RetroColors.creamLight,
        borderWidth: 2,
        shadowOffset: 2,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: RetroTheme.pixelBox(
              color: RetroColors.cream,
              borderWidth: 2,
              shadowOffset: 0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  number,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.terracotta,
                    height: 1.0,
                  ),
                ),
                Icon(icon, size: 18, color: RetroColors.charcoal),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.charcoal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: RetroColors.charcoalMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 04. QUESTION HINTS SHEET ('SORU İPUÇLARI')
Future<String?> showQuestionHintsSheet(
  BuildContext context, {
  required List<QuestionHint> hints,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (ctx) => _QuestionHintsSheetContent(hints: hints),
  );
}

class _QuestionHintsSheetContent extends StatefulWidget {
  final List<QuestionHint> hints;

  const _QuestionHintsSheetContent({required this.hints});

  @override
  State<_QuestionHintsSheetContent> createState() =>
      _QuestionHintsSheetContentState();
}

class _QuestionHintsSheetContentState extends State<_QuestionHintsSheetContent> {
  String? _selected;

  IconData _iconFor(String key) {
    switch (key) {
      case 'glasses':
        return Icons.visibility;
      case 'hat':
        return Icons.workspace_premium;
      case 'beard':
        return Icons.face_retouching_natural;
      case 'hair':
        return Icons.face;
      case 'armor':
        return Icons.shield;
      case 'cloak':
        return Icons.checkroom;
      case 'scar':
        return Icons.flash_on;
      case 'bald':
        return Icons.circle_outlined;
      case 'earrings':
        return Icons.diamond_outlined;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mustard Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: RetroColors.mustard,
                border: Border(
                  bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'SORU İPUÇLARI',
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
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 26,
                      height: 26,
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
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  const Text(
                    'BİR SORU SEÇİN',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.hints.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 3.1,
                    ),
                    itemBuilder: (context, index) {
                      final hint = widget.hints[index];
                      final selected = _selected == hint.text;
                      return GestureDetector(
                        onTap: () => setState(() => _selected = hint.text),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: RetroTheme.pixelBox(
                            color: selected
                                ? RetroColors.mustard
                                : RetroColors.creamLight,
                            borderColor: selected
                                ? RetroColors.terracotta
                                : RetroColors.charcoal,
                            shadowOffset: selected ? 0 : 2,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _iconFor(hint.iconKey),
                                size: 15,
                                color: RetroColors.charcoal,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  hint.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Courier',
                                    fontFamilyFallback: [
                                      'Consolas',
                                      'monospace'
                                    ],
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: RetroColors.charcoal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  RetroButton(
                    label: 'SORUYU SOR',
                    icon: Icons.play_arrow,
                    backgroundColor: RetroColors.terracotta,
                    textColor: RetroColors.onAccent,
                    expand: true,
                    onPressed: _selected == null
                        ? null
                        : () => Navigator.of(context).pop(_selected),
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

/// 05. CONFIRMATION MODAL — SON TAHMİN
Future<bool> showFinalGuessConfirmModal(
  BuildContext context, {
  required Character character,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xAA1F2421),
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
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
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    color: RetroColors.terracotta,
                    border: Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: const Text(
                    'SON TAHMİN',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.onAccent,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'BU KİŞİ [${character.name}] MU?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: RetroTheme.pixelBox(
                          color: RetroColors.cream,
                          shadowOffset: 2,
                        ),
                        child: PixelAvatar(character: character, size: 76),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'SON TAHMİN HAKKINIZ!\nYANLIŞ OLURSA RAKİP KAZANIR. EMİN MİSİNİZ?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: RetroColors.charcoalMuted,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: RetroButton(
                              label: 'ONAYLA',
                              backgroundColor: RetroColors.mustard,
                              textColor: RetroColors.charcoal,
                              onPressed: () => Navigator.of(ctx).pop(true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RetroButton(
                              label: 'İPTAL',
                              backgroundColor: RetroColors.cream,
                              textColor: RetroColors.charcoal,
                              onPressed: () => Navigator.of(ctx).pop(false),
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
        ),
      );
    },
  );
  return result ?? false;
}

/// 05. CONFIRMATION MODAL — OYUNDAN ÇIK
Future<bool> showExitGameModal(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xAA1F2421),
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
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
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    color: RetroColors.charcoal,
                    border: Border(
                      bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                    ),
                  ),
                  child: const Text(
                    'OYUNDAN ÇIK',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.mustard,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'OYUNDAN ÇIKMAK İSTEDİĞİNİZE EMİN MİSİNİZ?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'MEVCUT OYUN KAYDEDİLMEYECEKTİR.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: RetroColors.charcoalMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: RetroButton(
                              label: 'ONAYLA',
                              backgroundColor: RetroColors.terracotta,
                              textColor: RetroColors.onAccent,
                              onPressed: () => Navigator.of(ctx).pop(true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RetroButton(
                              label: 'İPTAL',
                              backgroundColor: RetroColors.cream,
                              textColor: RetroColors.charcoal,
                              onPressed: () => Navigator.of(ctx).pop(false),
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
        ),
      );
    },
  );
  return result ?? false;
}
