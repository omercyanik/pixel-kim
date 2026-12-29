import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/character.dart';

class TraitQuestion {
  final String id;
  final String text;
  final bool Function(Character c) predicate;

  const TraitQuestion({
    required this.id,
    required this.text,
    required this.predicate,
  });
}

enum BotDifficulty {
  rookie, // ÇAYLAK
  detective, // DEDEKTİF
  master, // USTA (Sherlock)
}

/// Evaluates structured trait questions against CharacterTraits for:
/// - Daily Mystery (Wordle mode)
/// - Solo vs Smart Bot AI (information-gain optimal question selection)
/// - X-Ray (Röntgen) Joker in 2-player games
class TraitEvaluator {
  TraitEvaluator._();

  static bool _isDarkHair(Color c) {
    final l = HSLColor.fromColor(c).lightness;
    return l < 0.30;
  }

  static bool _isLightHair(Color c) {
    final hsl = HSLColor.fromColor(c);
    return hsl.lightness > 0.62;
  }

  static bool _isRedOrColoredHair(Color c) {
    final hsl = HSLColor.fromColor(c);
    return hsl.saturation > 0.42 && (hsl.hue < 35 || hsl.hue > 100);
  }

  static bool _isRedOutfit(Color c) {
    final hsl = HSLColor.fromColor(c);
    return hsl.saturation > 0.35 && (hsl.hue < 25 || hsl.hue > 335);
  }

  static final List<TraitQuestion> allQuestions = [
    TraitQuestion(
      id: 'glasses',
      text: 'GÖZLÜKLÜ MÜ?',
      predicate: (c) => c.traits.hasGlasses,
    ),
    TraitQuestion(
      id: 'facial_hair',
      text: 'SAKALLI VEYA BIYIKLI MI?',
      predicate: (c) => c.traits.facialHair != FacialHair.none,
    ),
    TraitQuestion(
      id: 'full_beard',
      text: 'GÜR SAKALLI MI?',
      predicate: (c) => c.traits.facialHair == FacialHair.fullBeard,
    ),
    TraitQuestion(
      id: 'mustache',
      text: 'BIYIKLI MI?',
      predicate: (c) => c.traits.facialHair == FacialHair.mustache,
    ),
    TraitQuestion(
      id: 'headgear',
      text: 'ŞAPKA / TAÇ / KASK / BANT VAR MI?',
      predicate: (c) => c.traits.headgear != Headgear.none,
    ),
    TraitQuestion(
      id: 'crown_helmet',
      text: 'TAÇ VEYA MİĞFER TAKIYOR MU?',
      predicate: (c) =>
          c.traits.headgear == Headgear.crown ||
          c.traits.headgear == Headgear.helmet ||
          c.traits.headgear == Headgear.astronautHelmet,
    ),
    TraitQuestion(
      id: 'bald',
      text: 'KEL Mİ?',
      predicate: (c) => c.traits.hairStyle == HairStyle.bald,
    ),
    TraitQuestion(
      id: 'long_hair',
      text: 'UZUN VEYA ÖRGÜ SAÇLI MI?',
      predicate: (c) =>
          c.traits.hairStyle == HairStyle.longStraight ||
          c.traits.hairStyle == HairStyle.braids ||
          c.traits.hairStyle == HairStyle.ponytail,
    ),
    TraitQuestion(
      id: 'curly_afro',
      text: 'KIVIRCIK VEYA AFRO SAÇLI MI?',
      predicate: (c) =>
          c.traits.hairStyle == HairStyle.curly ||
          c.traits.hairStyle == HairStyle.afro,
    ),
    TraitQuestion(
      id: 'dark_hair',
      text: 'SİYAH / KOYU SAÇLI MI?',
      predicate: (c) =>
          c.traits.hairStyle != HairStyle.bald &&
          _isDarkHair(c.traits.hairColor),
    ),
    TraitQuestion(
      id: 'light_hair',
      text: 'SARI / BEYAZ / GÜMÜŞ SAÇLI MI?',
      predicate: (c) =>
          c.traits.hairStyle != HairStyle.bald &&
          _isLightHair(c.traits.hairColor),
    ),
    TraitQuestion(
      id: 'colored_hair',
      text: 'KIZIL VEYA RENKLİ SAÇLI MI?',
      predicate: (c) =>
          c.traits.hairStyle != HairStyle.bald &&
          _isRedOrColoredHair(c.traits.hairColor),
    ),
    TraitQuestion(
      id: 'armor_cloak',
      text: 'ZIRHLI VEYA PELERİNLİ Mİ?',
      predicate: (c) =>
          c.traits.outfitStyle == OutfitStyle.armor ||
          c.traits.outfitStyle == OutfitStyle.cape ||
          c.traits.outfitStyle == OutfitStyle.furCloak,
    ),
    TraitQuestion(
      id: 'suit_robe',
      text: 'TAKIM ELBİSELİ VEYA CÜBBELİ Mİ?',
      predicate: (c) =>
          c.traits.outfitStyle == OutfitStyle.suit ||
          c.traits.outfitStyle == OutfitStyle.robe,
    ),
    TraitQuestion(
      id: 'face_mark',
      text: 'YARA İZİ / GÖZ BANDI / KÜPE VAR MI?',
      predicate: (c) => c.traits.faceMark != FaceMark.none,
    ),
    TraitQuestion(
      id: 'red_outfit',
      text: 'KIRMIZI / BORDO GİYİYOR MU?',
      predicate: (c) => _isRedOutfit(c.traits.outfitColor),
    ),
  ];

  /// Returns a true fact about [target] for the X-Ray (Röntgen) Joker.
  static String generateXRayClue(Character target, {Random? random}) {
    final rng = random ?? Random();
    final trueFacts = <String>[];
    final falseFacts = <String>[];

    for (final q in allQuestions) {
      if (q.predicate(target)) {
        trueFacts.add('✓ ${q.text.replaceAll('?', '')}: EVET!');
      } else {
        falseFacts.add('✕ ${q.text.replaceAll('?', '')}: HAYIR!');
      }
    }

    if (trueFacts.isNotEmpty) {
      return trueFacts[rng.nextInt(trueFacts.length)];
    }
    return falseFacts[rng.nextInt(falseFacts.length)];
  }

  /// Smart Bot question picker using information-gain splitting.
  static TraitQuestion pickBotQuestion({
    required List<Character> remainingCandidates,
    required Set<String> askedQuestionIds,
    required BotDifficulty difficulty,
    Random? random,
  }) {
    final rng = random ?? Random();
    final available = allQuestions
        .where((q) => !askedQuestionIds.contains(q.id))
        .toList();
    if (available.isEmpty) {
      return allQuestions[rng.nextInt(allQuestions.length)];
    }

    if (difficulty == BotDifficulty.rookie) {
      return available[rng.nextInt(available.length)];
    }

    final half = remainingCandidates.length / 2.0;
    available.sort((a, b) {
      final countA = remainingCandidates.where(a.predicate).length;
      final countB = remainingCandidates.where(b.predicate).length;
      final scoreA = (countA - half).abs();
      final scoreB = (countB - half).abs();
      return scoreA.compareTo(scoreB);
    });

    if (difficulty == BotDifficulty.master) {
      return available.first;
    }

    // Detective: pick randomly among top 3 best splitting questions
    final top = available.take(3).toList();
    return top[rng.nextInt(top.length)];
  }
}
