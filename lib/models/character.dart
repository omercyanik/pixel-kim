import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';

enum SetCategory {
  screen,
  sports,
  culture,
  custom,
}

enum HairStyle {
  short,
  curly,
  longStraight,
  spiky,
  bald,
  bob,
  braids,
  mohawk,
  afro,
  ponytail,
}

enum FacialHair {
  none,
  mustache,
  shortBeard,
  fullBeard,
  goatee,
}

enum Headgear {
  none,
  crown,
  helmet,
  cap,
  headband,
  wizardHat,
  fedora,
  heroMask,
  hood,
  iceSpikes,
  strawHat,
  chefHat,
  turban,
  beret,
  headphones,
  laurel,
  visor,
  astronautHelmet,
  ninjaBand,
}

enum OutfitStyle {
  tunic,
  armor,
  furCloak,
  robe,
  jersey,
  cape,
  suit,
}

enum FaceMark {
  none,
  scar,
  burnScar,
  eyepatch,
  warPaint,
  whiteEyes,
  earrings,
}

class CharacterTraits {
  final Color skinTone;
  final HairStyle hairStyle;
  final Color hairColor;
  final bool hasGlasses;
  final Headgear headgear;
  final Color headgearColor;
  final FacialHair facialHair;
  final OutfitStyle outfitStyle;
  final Color outfitColor;
  final Color accentColor;
  final FaceMark faceMark;
  final Color backdropColor;

  const CharacterTraits({
    required this.skinTone,
    required this.hairStyle,
    required this.hairColor,
    this.hasGlasses = false,
    this.headgear = Headgear.none,
    this.headgearColor = const Color(0xFFE9B44C),
    this.facialHair = FacialHair.none,
    this.outfitStyle = OutfitStyle.tunic,
    required this.outfitColor,
    this.accentColor = const Color(0xFFE9B44C),
    this.faceMark = FaceMark.none,
    this.backdropColor = const Color(0xFFE8DFC5),
  });

  /// Unique signature string to guarantee no two characters in a set look identical.
  String get visualSignature => [
        skinTone.toARGB32(),
        hairStyle.name,
        hairColor.toARGB32(),
        hasGlasses,
        headgear.name,
        headgearColor.toARGB32(),
        facialHair.name,
        outfitStyle.name,
        outfitColor.toARGB32(),
        faceMark.name,
      ].join('|');
}

class Character {
  final String id;
  final String name;
  final String tagline;
  final CharacterTraits traits;

  /// Optional PNG pixel-art asset path for custom / future sprite packs.
  final String? assetPath;

  /// Optional in-memory 32x32 pixelated PNG bytes (e.g. from Custom Set Creator).
  final Uint8List? imageBytes;

  const Character({
    required this.id,
    required this.name,
    required this.tagline,
    required this.traits,
    this.assetPath,
    this.imageBytes,
  });
}

class QuestionHint {
  final String text;
  final String iconKey;

  const QuestionHint({
    required this.text,
    required this.iconKey,
  });
}

class CharacterSet {
  final String id;
  final String title;
  final String subtitle;
  final SetCategory category;
  final bool isPro;
  final Color badgeColor;
  final List<Character> characters;
  final List<QuestionHint> suggestedQuestions;

  const CharacterSet({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    this.isPro = false,
    required this.badgeColor,
    required this.characters,
    required this.suggestedQuestions,
  });
}
