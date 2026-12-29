import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/sets/set_palettes.dart';
import '../models/character.dart';
import '../theme/retro_theme.dart';

class CustomCharacterDraft {
  final String id;
  final String name;
  final Uint8List? imageBytes;
  final CharacterTraits? fallbackTraits;

  const CustomCharacterDraft({
    required this.id,
    required this.name,
    this.imageBytes,
    this.fallbackTraits,
  });

  Character toCharacter() {
    return Character(
      id: id,
      name: name.trim().isEmpty ? 'KARAKTER' : name.trim().toUpperCase(),
      tagline: 'Özel karakter',
      traits: fallbackTraits ??
          const CharacterTraits(
            skinTone: SetPalettes.skinFair,
            hairStyle: HairStyle.short,
            hairColor: SetPalettes.hairBlack,
            outfitColor: SetPalettes.colNavy,
          ),
      imageBytes: imageBytes,
    );
  }
}

class CustomSetRecord {
  final String id;
  final String title;
  final List<CustomCharacterDraft> characters;

  const CustomSetRecord({
    required this.id,
    required this.title,
    required this.characters,
  });

  CharacterSet toCharacterSet() {
    return CharacterSet(
      id: id,
      title: title.toUpperCase(),
      subtitle: 'Kendi oluşturduğun 32x32 özel set',
      category: SetCategory.custom,
      isPro: false,
      badgeColor: RetroColors.terracotta,
      characters: characters.map((c) => c.toCharacter()).toList(),
      suggestedQuestions: const [
        QuestionHint(text: 'GÖZLÜKLÜ MÜ?', iconKey: 'glasses'),
        QuestionHint(text: 'ŞAPKALI MI?', iconKey: 'hat'),
        QuestionHint(text: 'SAKALLI / BIYIKLI MI?', iconKey: 'beard'),
        QuestionHint(text: 'UZUN SAÇLI MI?', iconKey: 'hair'),
        QuestionHint(text: 'GÜLÜMSÜYOR MU?', iconKey: 'hair'),
        QuestionHint(text: 'KOYU SAÇLI MI?', iconKey: 'hair'),
        QuestionHint(text: 'SARI / KIZIL SAÇLI MI?', iconKey: 'hair'),
        QuestionHint(text: 'KÜPELİ Mİ?', iconKey: 'earrings'),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'characters': characters
            .map(
              (c) => {
                'id': c.id,
                'name': c.name,
                'b64': c.imageBytes != null ? base64Encode(c.imageBytes!) : null,
              },
            )
            .toList(),
      };

  factory CustomSetRecord.fromJson(Map<String, dynamic> json) {
    final rawChars = (json['characters'] as List?) ?? const [];
    final chars = <CustomCharacterDraft>[];
    for (final item in rawChars) {
      if (item is Map) {
        final b64 = item['b64'] as String?;
        chars.add(
          CustomCharacterDraft(
            id: item['id'] as String? ?? 'custom_${chars.length}',
            name: item['name'] as String? ?? 'KARAKTER',
            imageBytes: b64 != null ? base64Decode(b64) : null,
          ),
        );
      }
    }
    return CustomSetRecord(
      id: json['id'] as String? ?? 'custom_set',
      title: json['title'] as String? ?? 'ÖZEL SET',
      characters: chars,
    );
  }
}

/// Persists user-created 32x32 custom character sets in SharedPreferences.
class CustomSetsStore extends ChangeNotifier {
  static const _kStorageKey = 'piksel_custom_sets_v1';

  final List<CustomSetRecord> _records = [];

  List<CustomSetRecord> get records => List.unmodifiable(_records);
  List<CharacterSet> get characterSets =>
      _records.map((r) => r.toCharacterSet()).toList();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStorageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _records
          ..clear()
          ..addAll(
            decoded
                .whereType<Map>()
                .map((m) => CustomSetRecord.fromJson(Map<String, dynamic>.from(m))),
          );
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_records.map((r) => r.toJson()).toList());
      await prefs.setString(_kStorageKey, raw);
    } catch (_) {}
  }

  Future<CharacterSet> saveNewSet({
    required String title,
    required List<CustomCharacterDraft> characters,
  }) async {
    final record = CustomSetRecord(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'ÖZEL SETİM' : title.trim().toUpperCase(),
      characters: characters,
    );
    _records.insert(0, record);
    await _save();
    notifyListeners();
    return record.toCharacterSet();
  }

  Future<void> deleteSet(String setId) async {
    _records.removeWhere((r) => r.id == setId);
    await _save();
    notifyListeners();
  }
}
