import 'package:flutter_test/flutter_test.dart';
import 'package:piksel_kim/data/character_sets.dart';

void main() {
  group('CharacterSetsData integrity (16 sets)', () {
    test('has 16 themed sets with 24 characters each (384 total)', () {
      expect(CharacterSetsData.allSets.length, 16);
      expect(CharacterSetsData.totalCharacterCount, 384);
      int total = 0;
      for (final set in CharacterSetsData.allSets) {
        expect(
          set.characters.length,
          24,
          reason: '${set.title} should have exactly 24 characters',
        );
        expect(set.suggestedQuestions.length, greaterThanOrEqualTo(8));
        total += set.characters.length;
      }
      expect(total, 384);
    });

    test('has 3 free sets and 13 PRO sets', () {
      final freeCount =
          CharacterSetsData.allSets.where((s) => !s.isPro).length;
      final proCount = CharacterSetsData.allSets.where((s) => s.isPro).length;
      expect(freeCount, 3);
      expect(proCount, 13);
    });

    test('every character has unique ID, name, and visual signature per set', () {
      final globalIds = <String>{};
      for (final set in CharacterSetsData.allSets) {
        final names = <String>{};
        final signatures = <String>{};
        for (final c in set.characters) {
          expect(
            globalIds.add(c.id),
            isTrue,
            reason: 'Duplicate character ID: ${c.id}',
          );
          expect(
            names.add(c.name),
            isTrue,
            reason: 'Duplicate name in ${set.title}: ${c.name}',
          );
          expect(
            signatures.add(c.traits.visualSignature),
            isTrue,
            reason: 'Duplicate visual traits in ${set.title}: ${c.name}',
          );
        }
      }
    });
  });
}
