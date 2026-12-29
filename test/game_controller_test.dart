import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:piksel_kim/data/character_sets.dart';
import 'package:piksel_kim/state/game_controller.dart';

void main() {
  group('GameController Pass & Play flow', () {
    late GameController controller;

    setUp(() {
      controller = GameController(
        characterSet: CharacterSetsData.dragonAndThroneSet,
        player1Name: 'ALİ',
        player2Name: 'AYŞE',
        bestOfRounds: 3,
        random: Random(42),
      );
    });

    test('completes secret picks, privacy handoffs, card flip, and correct guess', () {
      expect(controller.phase, GamePhase.pickSecretP1);
      expect(controller.currentPlayer, 1);

      final p1Pick = CharacterSetsData.dragonAndThroneSet.characters[0];
      final p2Pick = CharacterSetsData.dragonAndThroneSet.characters[1];

      // P1 selects secret
      controller.selectPendingPick(p1Pick);
      controller.confirmSecretPick();
      expect(controller.secretP1, p1Pick);
      expect(controller.phase, GamePhase.handoffToPickP2);
      expect(controller.currentPlayer, 2);

      // Handoff to P2 pick
      controller.proceedFromPrivacyCurtain();
      expect(controller.phase, GamePhase.pickSecretP2);

      // P2 selects secret
      controller.selectPendingPick(p2Pick);
      controller.confirmSecretPick();
      expect(controller.secretP2, p2Pick);
      expect(controller.phase, GamePhase.handoffToTurn);
      expect(controller.currentPlayer, 1);

      // Enter P1 board
      controller.proceedFromPrivacyCurtain();
      expect(controller.phase, GamePhase.playing);
      expect(controller.remainingOpenCount, 24);

      // P1 eliminates and restores a card
      controller.toggleEliminateCard(p1Pick.id);
      expect(controller.remainingOpenCount, 23);
      controller.toggleEliminateCard(p1Pick.id);
      expect(controller.remainingOpenCount, 24);

      // P1 ends turn -> Privacy curtain for P2
      controller.endTurn();
      expect(controller.phase, GamePhase.handoffToTurn);
      expect(controller.currentPlayer, 2);

      // P2 plays and guesses P1's secret correctly
      controller.proceedFromPrivacyCurtain();
      controller.makeFinalGuess(p1Pick);
      expect(controller.phase, GamePhase.roundOver);
      expect(controller.roundWinner, 2);
      expect(controller.scoreP2, 1);
      expect(controller.scoreP1, 0);
    });

    test('wrong final guess awards the round to the opponent', () {
      final chars = CharacterSetsData.dragonAndThroneSet.characters;
      controller.selectPendingPick(chars[0]);
      controller.confirmSecretPick();
      controller.proceedFromPrivacyCurtain();
      controller.selectPendingPick(chars[1]);
      controller.confirmSecretPick();
      controller.proceedFromPrivacyCurtain();

      // P1 guesses wrong (chars[2] instead of chars[1])
      controller.makeFinalGuess(chars[2]);
      expect(controller.phase, GamePhase.roundOver);
      expect(controller.roundWinner, 2);
      expect(controller.scoreP2, 1);

      // Next round resets eliminations & secrets but preserves score
      controller.startNextRound();
      expect(controller.roundNumber, 2);
      expect(controller.scoreP2, 1);
      expect(controller.phase, GamePhase.handoffToPickP1);
    });
  });
}
