import 'package:material_ui/material_ui.dart';
import '../models/character.dart';
import '../theme/retro_theme.dart';

/// Crisp 32x32 pixel-art avatar renderer (1,024 pixels — 4x detail over 16x16).
/// Supports:
/// - In-memory 32x32 pixelated PNG bytes (from Custom Set Creator)
/// - Bundled PNG asset paths (FilterQuality.none)
/// - Rich 32x32 programmatic pixel-art portrait with Paint()..isAntiAlias = false
class PixelAvatar extends StatelessWidget {
  final Character character;
  final double size;

  const PixelAvatar({
    super.key,
    required this.character,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    if (character.imageBytes != null) {
      return SizedBox(
        width: size,
        height: size,
        child: Image.memory(
          character.imageBytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.none,
          gaplessPlayback: true,
        ),
      );
    }

    if (character.assetPath != null) {
      return SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          character.assetPath!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.none,
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size.square(size),
        painter: _PixelAvatar32Painter(traits: character.traits),
      ),
    );
  }
}

class _PixelAvatar32Painter extends CustomPainter {
  final CharacterTraits traits;

  const _PixelAvatar32Painter({required this.traits});

  Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  Color _lighten(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final px = size.width / 32.0;
    final paint = Paint()
      ..isAntiAlias = false
      ..style = PaintingStyle.fill;

    void rect(int x, int y, int w, int h, Color color) {
      paint.color = color;
      canvas.drawRect(
        Rect.fromLTWH(
          (x * px).floorToDouble(),
          (y * px).floorToDouble(),
          ((x + w) * px).ceilToDouble() - (x * px).floorToDouble(),
          ((y + h) * px).ceilToDouble() - (y * px).floorToDouble(),
        ),
        paint,
      );
    }

    void dot(int x, int y, Color color) => rect(x, y, 1, 1, color);

    const outline = RetroColors.charcoal;
    final bg = traits.backdropColor;
    final bgDark = _darken(bg, 0.06);
    final skin = traits.skinTone;
    final skinDark = _darken(skin, 0.11);
    final skinDeep = _darken(skin, 0.22);
    final skinLight = _lighten(skin, 0.08);
    final hair = traits.hairColor;
    final hairDark = _darken(hair, 0.10);
    final hairLight = _lighten(hair, 0.14);
    final outfit = traits.outfitColor;
    final outfitDark = _darken(outfit, 0.13);
    final outfitLight = _lighten(outfit, 0.12);
    final accent = traits.accentColor;

    // 1. Background with subtle 32x32 retro corner dithering
    rect(0, 0, 32, 32, bg);
    rect(0, 0, 32, 1, bgDark);
    rect(0, 31, 32, 1, bgDark);
    rect(0, 0, 1, 32, bgDark);
    rect(31, 0, 1, 32, bgDark);
    dot(2, 2, bgDark);
    dot(29, 2, bgDark);
    dot(2, 29, bgDark);
    dot(29, 29, bgDark);

    // 2. Back hair (long, braids, bob, curly, afro, ponytail)
    switch (traits.hairStyle) {
      case HairStyle.longStraight:
        rect(6, 6, 20, 20, outline);
        rect(7, 7, 18, 18, hair);
        rect(8, 10, 1, 13, hairLight);
        rect(23, 10, 1, 13, hairDark);
        break;
      case HairStyle.braids:
        rect(6, 7, 20, 20, outline);
        rect(7, 8, 18, 18, hair);
        // Distinct braided side locks with ties
        for (int y = 16; y <= 24; y += 2) {
          dot(7, y, hairLight);
          dot(24, y, hairLight);
        }
        rect(6, 22, 3, 2, accent);
        rect(23, 22, 3, 2, accent);
        break;
      case HairStyle.bob:
        rect(6, 6, 20, 16, outline);
        rect(7, 7, 18, 14, hair);
        rect(7, 19, 3, 2, hairDark);
        rect(22, 19, 3, 2, hairDark);
        break;
      case HairStyle.curly:
        rect(5, 4, 22, 17, outline);
        rect(6, 5, 20, 15, hair);
        dot(5, 8, hair);
        dot(26, 8, hair);
        dot(5, 13, hair);
        dot(26, 13, hair);
        dot(8, 6, hairLight);
        dot(22, 6, hairLight);
        dot(7, 12, hairLight);
        dot(24, 12, hairLight);
        break;
      case HairStyle.afro:
        rect(3, 2, 26, 16, outline);
        rect(4, 3, 24, 14, hair);
        rect(6, 4, 2, 2, hairLight);
        rect(14, 3, 3, 1, hairLight);
        rect(23, 5, 2, 2, hairLight);
        rect(5, 10, 2, 2, hairDark);
        rect(25, 10, 2, 2, hairDark);
        break;
      case HairStyle.ponytail:
        rect(23, 9, 5, 13, outline);
        rect(24, 10, 3, 11, hair);
        dot(25, 12, hairLight);
        rect(22, 10, 2, 2, accent);
        break;
      case HairStyle.short:
      case HairStyle.spiky:
      case HairStyle.bald:
      case HairStyle.mohawk:
        break;
    }

    // 3. Cape behind shoulders
    if (traits.outfitStyle == OutfitStyle.cape) {
      rect(2, 22, 28, 10, outline);
      rect(3, 23, 26, 9, accent);
      rect(5, 24, 2, 8, _darken(accent, 0.14));
      rect(25, 24, 2, 8, _darken(accent, 0.14));
    }

    // 4. Torso, Neck & Outfit (32x32 rich detailing)
    rect(4, 24, 24, 8, outline);
    rect(5, 25, 22, 7, outfit);
    // Shoulder bevels
    rect(4, 24, 2, 2, bg);
    rect(26, 24, 2, 2, bg);
    rect(5, 24, 2, 1, outline);
    rect(25, 24, 2, 1, outline);
    // Neck with chin shadow
    rect(12, 21, 8, 5, outline);
    rect(13, 22, 6, 4, skin);
    rect(13, 22, 6, 1, skinDark);

    switch (traits.outfitStyle) {
      case OutfitStyle.furCloak:
        rect(3, 22, 26, 6, outline);
        rect(4, 23, 24, 5, outfit);
        for (int x = 5; x <= 26; x += 3) {
          rect(x, 23, 2, 2, outfitLight);
          dot(x + 1, 25, outfitDark);
          dot(x, 26, outfitLight);
        }
        // Silver/gold cloak clasp
        rect(14, 25, 4, 3, outline);
        rect(15, 26, 2, 1, accent);
        break;
      case OutfitStyle.armor:
        // Pauldrons + metallic chest highlight
        rect(4, 23, 6, 5, outline);
        rect(5, 24, 4, 3, accent);
        rect(6, 24, 2, 1, _lighten(accent, 0.18));
        rect(22, 23, 6, 5, outline);
        rect(23, 24, 4, 3, accent);
        rect(24, 24, 2, 1, _lighten(accent, 0.18));
        rect(15, 26, 2, 6, outfitDark);
        rect(14, 26, 4, 2, accent);
        break;
      case OutfitStyle.jersey:
        // Sleeveless jersey straps + V-neck + pixel number bar
        rect(5, 25, 4, 7, skin);
        rect(23, 25, 4, 7, skin);
        rect(9, 25, 14, 7, outfit);
        rect(11, 25, 10, 2, accent);
        rect(12, 25, 8, 1, skin);
        rect(14, 28, 4, 3, accent);
        rect(15, 29, 2, 1, outfit);
        break;
      case OutfitStyle.suit:
        // Crisp lapel + white shirt + tie
        rect(11, 25, 10, 7, RetroColors.creamLight);
        rect(10, 25, 2, 7, outfitDark);
        rect(20, 25, 2, 7, outfitDark);
        rect(15, 26, 2, 6, accent);
        rect(14, 25, 4, 2, accent);
        break;
      case OutfitStyle.robe:
        rect(14, 25, 4, 7, accent);
        rect(13, 25, 1, 7, outfitDark);
        rect(18, 25, 1, 7, outfitDark);
        rect(15, 27, 2, 1, outfitLight);
        break;
      case OutfitStyle.cape:
        rect(7, 25, 18, 7, outfit);
        rect(12, 25, 8, 2, accent);
        rect(14, 28, 4, 2, accent);
        break;
      case OutfitStyle.tunic:
        rect(12, 25, 8, 2, accent);
        rect(15, 27, 2, 5, outfitDark);
        dot(15, 28, accent);
        dot(15, 30, accent);
        break;
    }

    // 5. Sculpted Head & Ears (14x14 face interior)
    rect(8, 8, 16, 15, outline);
    rect(9, 9, 14, 13, skin);
    // Rounded chin corners (pixel chamfer)
    dot(8, 22, bg);
    dot(23, 22, bg);
    dot(9, 22, outline);
    dot(22, 22, outline);
    // Ears
    rect(7, 13, 2, 4, outline);
    rect(8, 14, 1, 2, skinDark);
    rect(23, 13, 2, 4, outline);
    rect(23, 14, 1, 2, skinDark);
    // Forehead highlight, cheekbones & nose bridge
    rect(11, 9, 10, 2, skinLight);
    rect(15, 14, 2, 3, skinDark);
    rect(15, 16, 2, 1, skinLight);
    dot(10, 17, skinDark);
    dot(21, 17, skinDark);
    rect(10, 21, 12, 1, skinDark);

    // 6. Top Hair (over forehead)
    switch (traits.hairStyle) {
      case HairStyle.short:
        rect(8, 6, 16, 4, outline);
        rect(9, 7, 14, 3, hair);
        rect(11, 7, 4, 1, hairLight);
        rect(18, 8, 3, 1, hairLight);
        rect(9, 10, 2, 2, hair);
        rect(21, 10, 2, 2, hair);
        break;
      case HairStyle.curly:
        rect(7, 5, 18, 5, outline);
        rect(8, 6, 16, 4, hair);
        rect(10, 6, 3, 1, hairLight);
        rect(18, 6, 3, 1, hairLight);
        rect(8, 10, 2, 3, hair);
        rect(22, 10, 2, 3, hair);
        break;
      case HairStyle.longStraight:
        rect(8, 6, 16, 4, outline);
        rect(9, 7, 14, 3, hair);
        rect(12, 7, 6, 1, hairLight);
        rect(8, 10, 2, 5, hair);
        rect(22, 10, 2, 5, hair);
        break;
      case HairStyle.braids:
        rect(8, 6, 16, 4, outline);
        rect(9, 7, 14, 3, hair);
        rect(13, 7, 5, 1, hairLight);
        rect(8, 10, 2, 6, hair);
        rect(22, 10, 2, 6, hair);
        break;
      case HairStyle.bob:
        rect(8, 6, 16, 4, outline);
        rect(9, 7, 14, 3, hair);
        rect(11, 7, 5, 1, hairLight);
        rect(9, 10, 2, 4, hair);
        rect(21, 10, 2, 4, hair);
        break;
      case HairStyle.spiky:
        rect(8, 6, 16, 4, outline);
        rect(10, 3, 3, 3, outline);
        rect(15, 2, 3, 4, outline);
        rect(20, 3, 3, 3, outline);
        rect(9, 7, 14, 3, hair);
        rect(11, 4, 1, 3, hair);
        rect(16, 3, 1, 4, hairLight);
        rect(21, 4, 1, 3, hair);
        break;
      case HairStyle.mohawk:
        rect(13, 2, 6, 8, outline);
        rect(14, 3, 4, 7, hair);
        rect(15, 3, 2, 5, hairLight);
        break;
      case HairStyle.afro:
        rect(7, 5, 18, 5, hair);
        rect(11, 6, 4, 1, hairLight);
        rect(18, 6, 3, 1, hairLight);
        break;
      case HairStyle.ponytail:
        rect(8, 6, 16, 4, outline);
        rect(9, 7, 14, 3, hair);
        rect(12, 7, 6, 1, hairLight);
        break;
      case HairStyle.bald:
        rect(9, 8, 14, 2, skin);
        rect(12, 9, 5, 1, skinLight);
        break;
    }

    // 7. Eyebrows, Expressive 2x2 Eyes with Glint & Mouth
    final browColor = traits.hairStyle == HairStyle.bald ? outline : hairDark;
    rect(11, 12, 3, 1, browColor);
    rect(18, 12, 3, 1, browColor);

    final eyeColor = traits.faceMark == FaceMark.whiteEyes
        ? RetroColors.creamLight
        : outline;
    // Left eye
    rect(11, 14, 3, 2, eyeColor);
    if (traits.faceMark != FaceMark.whiteEyes) {
      dot(11, 15, RetroColors.creamLight);
    }
    // Right eye
    rect(18, 14, 3, 2, eyeColor);
    if (traits.faceMark != FaceMark.whiteEyes) {
      dot(18, 15, RetroColors.creamLight);
    }

    // Mouth / lips
    rect(14, 19, 4, 1, skinDeep);
    rect(15, 20, 2, 1, skinDark);

    // 8. Face Marks (32x32 crisp details)
    switch (traits.faceMark) {
      case FaceMark.scar:
        dot(18, 12, RetroColors.terracotta);
        dot(19, 13, RetroColors.terracotta);
        dot(20, 15, RetroColors.terracotta);
        dot(21, 16, RetroColors.terracotta);
        break;
      case FaceMark.burnScar:
        rect(18, 12, 4, 7, const Color(0xFF8C3B32));
        rect(19, 13, 2, 5, const Color(0xFF6E2B24));
        rect(18, 14, 3, 2, eyeColor);
        break;
      case FaceMark.eyepatch:
        rect(9, 12, 14, 1, outline);
        rect(10, 13, 5, 4, outline);
        rect(11, 14, 3, 2, const Color(0xFF353B38));
        break;
      case FaceMark.warPaint:
        rect(10, 16, 3, 2, const Color(0xFF2B4162));
        rect(19, 16, 3, 2, const Color(0xFF2B4162));
        break;
      case FaceMark.earrings:
        rect(7, 17, 2, 2, RetroColors.mustard);
        rect(23, 17, 2, 2, RetroColors.mustard);
        break;
      case FaceMark.whiteEyes:
      case FaceMark.none:
        break;
    }

    // 9. Facial Hair (32x32 textured)
    final beardColor =
        traits.hairStyle == HairStyle.bald && traits.hairColor == skin
            ? outline
            : hair;
    final beardLight = _lighten(beardColor, 0.12);
    switch (traits.facialHair) {
      case FacialHair.mustache:
        rect(12, 18, 8, 2, beardColor);
        dot(13, 18, beardLight);
        dot(18, 18, beardLight);
        break;
      case FacialHair.shortBeard:
        rect(10, 18, 12, 4, beardColor);
        rect(12, 21, 8, 2, beardColor);
        rect(14, 19, 4, 1, skinDeep);
        dot(12, 20, beardLight);
        dot(19, 20, beardLight);
        break;
      case FacialHair.fullBeard:
        rect(9, 17, 14, 6, beardColor);
        rect(11, 23, 10, 2, beardColor);
        rect(14, 19, 4, 1, skinDeep);
        dot(11, 20, beardLight);
        dot(15, 22, beardLight);
        dot(20, 20, beardLight);
        break;
      case FacialHair.goatee:
        rect(13, 18, 6, 1, beardColor);
        rect(13, 20, 6, 3, beardColor);
        rect(14, 23, 4, 1, beardColor);
        break;
      case FacialHair.none:
        break;
    }

    // 10. Glasses (32x32 frames + specular glint)
    if (traits.hasGlasses) {
      rect(10, 13, 5, 4, outline);
      rect(17, 13, 5, 4, outline);
      rect(15, 14, 2, 1, outline);
      rect(11, 14, 3, 2, const Color(0xFFCCE3EB));
      rect(18, 14, 3, 2, const Color(0xFFCCE3EB));
      dot(12, 15, outline);
      dot(19, 15, outline);
      dot(11, 14, RetroColors.creamLight);
      dot(18, 14, RetroColors.creamLight);
    }

    // 11. Headgear (all 19 types rendered crisply in 32x32!)
    final hg = traits.headgearColor;
    final hgDark = _darken(hg, 0.14);
    final hgLight = _lighten(hg, 0.14);
    switch (traits.headgear) {
      case Headgear.crown:
        rect(8, 2, 16, 6, outline);
        rect(9, 4, 14, 4, hg);
        rect(9, 2, 3, 2, hg);
        rect(14, 2, 4, 2, hg);
        rect(20, 2, 3, 2, hg);
        rect(15, 5, 2, 2, RetroColors.terracotta);
        dot(11, 5, RetroColors.creamLight);
        dot(20, 5, RetroColors.creamLight);
        break;
      case Headgear.helmet:
        rect(7, 4, 18, 11, outline);
        rect(8, 5, 16, 9, hg);
        rect(10, 6, 6, 2, hgLight);
        rect(8, 12, 16, 2, hgDark);
        rect(10, 13, 12, 3, outline);
        rect(11, 14, 4, 1, RetroColors.creamLight);
        rect(17, 14, 4, 1, RetroColors.creamLight);
        break;
      case Headgear.cap:
        rect(8, 4, 16, 6, outline);
        rect(9, 5, 14, 5, hg);
        rect(11, 6, 6, 1, hgLight);
        rect(7, 9, 20, 2, outline);
        rect(8, 9, 18, 1, hgDark);
        break;
      case Headgear.headband:
        rect(8, 9, 16, 3, outline);
        rect(9, 10, 14, 1, hg);
        rect(24, 10, 2, 2, hgDark);
        break;
      case Headgear.wizardHat:
        rect(13, 0, 6, 3, outline);
        rect(14, 1, 4, 2, hg);
        rect(10, 3, 12, 4, outline);
        rect(11, 4, 10, 3, hg);
        rect(6, 7, 20, 3, outline);
        rect(7, 8, 18, 1, hgDark);
        rect(10, 7, 12, 1, accent);
        break;
      case Headgear.fedora:
        rect(8, 3, 16, 5, outline);
        rect(9, 4, 14, 4, hg);
        rect(9, 6, 14, 2, accent);
        rect(5, 8, 22, 2, outline);
        rect(6, 8, 20, 1, hgDark);
        break;
      case Headgear.heroMask:
        rect(8, 12, 16, 5, outline);
        rect(9, 13, 14, 3, hg);
        rect(11, 14, 3, 2, RetroColors.creamLight);
        rect(18, 14, 3, 2, RetroColors.creamLight);
        break;
      case Headgear.hood:
        rect(5, 4, 22, 18, outline);
        rect(6, 5, 20, 4, hg);
        rect(6, 9, 3, 12, hg);
        rect(23, 9, 3, 12, hg);
        rect(7, 6, 18, 1, hgLight);
        break;
      case Headgear.iceSpikes:
        rect(9, 2, 2, 4, hg);
        rect(13, 0, 2, 6, hgLight);
        rect(17, 0, 2, 6, hgLight);
        rect(21, 2, 2, 4, hg);
        rect(9, 5, 14, 3, hg);
        break;
      case Headgear.strawHat:
        rect(8, 2, 16, 6, outline);
        rect(9, 3, 14, 5, hg);
        rect(9, 6, 14, 2, RetroColors.terracotta);
        rect(4, 8, 24, 2, outline);
        rect(5, 8, 22, 1, hgDark);
        break;
      case Headgear.chefHat:
        rect(7, 0, 18, 8, outline);
        rect(8, 1, 16, 7, RetroColors.creamLight);
        rect(11, 2, 1, 4, RetroColors.creamDark);
        rect(16, 2, 1, 4, RetroColors.creamDark);
        rect(20, 2, 1, 4, RetroColors.creamDark);
        rect(8, 8, 16, 2, outline);
        rect(9, 8, 14, 1, RetroColors.creamDark);
        break;
      case Headgear.turban:
        rect(6, 2, 20, 8, outline);
        rect(7, 3, 18, 6, hg);
        rect(8, 5, 16, 1, hgDark);
        rect(8, 7, 16, 1, hgDark);
        rect(14, 3, 4, 3, accent);
        dot(15, 4, RetroColors.creamLight);
        break;
      case Headgear.beret:
        rect(6, 3, 20, 6, outline);
        rect(7, 4, 18, 4, hg);
        rect(14, 2, 3, 1, outline);
        rect(8, 7, 16, 1, hgDark);
        break;
      case Headgear.headphones:
        rect(7, 4, 18, 2, outline);
        rect(8, 4, 16, 1, hg);
        rect(5, 11, 4, 7, outline);
        rect(23, 11, 4, 7, outline);
        rect(6, 12, 2, 5, hg);
        rect(24, 12, 2, 5, hg);
        break;
      case Headgear.laurel:
        rect(8, 8, 16, 2, hg);
        rect(7, 6, 2, 3, hg);
        rect(23, 6, 2, 3, hg);
        rect(14, 8, 4, 2, RetroColors.mustard);
        break;
      case Headgear.visor:
        rect(8, 12, 16, 5, outline);
        rect(9, 13, 14, 3, hg);
        rect(10, 13, 5, 1, RetroColors.creamLight);
        break;
      case Headgear.astronautHelmet:
        rect(5, 3, 22, 20, outline);
        rect(6, 4, 20, 2, RetroColors.creamLight);
        rect(6, 6, 2, 15, RetroColors.creamLight);
        rect(24, 6, 2, 15, RetroColors.creamLight);
        rect(6, 21, 20, 2, hg);
        // Visor glass reflection
        dot(10, 10, RetroColors.creamLight);
        dot(11, 9, RetroColors.creamLight);
        break;
      case Headgear.ninjaBand:
        rect(8, 8, 16, 4, outline);
        rect(9, 9, 14, 2, hg);
        rect(12, 9, 8, 2, const Color(0xFFD9DEE3));
        rect(14, 10, 4, 1, outline);
        break;
      case Headgear.none:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PixelAvatar32Painter oldDelegate) {
    return oldDelegate.traits.visualSignature != traits.visualSignature;
  }
}
