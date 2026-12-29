import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piksel_kim/data/character_sets.dart';
import 'package:piksel_kim/screens/daily_mystery_screen.dart';
import 'package:piksel_kim/screens/solo_bot_screen.dart';
import 'package:piksel_kim/screens/stats_screen.dart';
import 'package:piksel_kim/services/trait_evaluator.dart';
import 'package:piksel_kim/state/app_settings.dart';
import 'package:piksel_kim/state/game_controller.dart';
import 'package:piksel_kim/state/player_stats_store.dart';
import 'package:piksel_kim/theme/retro_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TraitEvaluator & SmartBot AI', () {
    test('master bot picks a near-50/50 splitting question', () {
      final chars = CharacterSetsData.dragonAndThroneSet.characters;
      final q = TraitEvaluator.pickBotQuestion(
        remainingCandidates: chars,
        askedQuestionIds: {},
        difficulty: BotDifficulty.master,
        random: Random(1),
      );
      final matchCount = chars.where(q.predicate).length;
      expect(matchCount, inInclusiveRange(6, 18));

      final clue = TraitEvaluator.generateXRayClue(chars.first, random: Random(1));
      expect(clue.isNotEmpty, isTrue);
    });
  });

  group('GameController Jokers, 5-Question & Bluff modes', () {
    test('jokers work once per player per round (X-Ray, Double Turn, Shuffle)', () {
      final c = GameController(
        characterSet: CharacterSetsData.dragonAndThroneSet,
        player1Name: 'ALİ',
        player2Name: 'AYŞE',
        random: Random(7),
      );
      final chars = CharacterSetsData.dragonAndThroneSet.characters;
      c.selectPendingPick(chars[0]);
      c.confirmSecretPick();
      c.proceedFromPrivacyCurtain();
      c.selectPendingPick(chars[1]);
      c.confirmSecretPick();
      c.proceedFromPrivacyCurtain();

      // X-Ray
      expect(c.canUseXRay, isTrue);
      final clue = c.useXRayJoker();
      expect(clue, isNotNull);
      expect(c.canUseXRay, isFalse);

      // Double Turn keeps currentPlayer == 1 on endTurn
      c.useDoubleTurnJoker();
      expect(c.canUseDoubleTurn, isFalse);
      c.endTurn();
      expect(c.currentPlayer, 1);
      expect(c.phase, GamePhase.playing);

      // Shuffle opponent board
      c.useShuffleOpponentJoker();
      expect(c.canUseShuffle, isFalse);
    });

    test('bluff mode catches a real bluff and awards caller', () {
      final c = GameController(
        characterSet: CharacterSetsData.dragonAndThroneSet,
        player1Name: 'ALİ',
        player2Name: 'AYŞE',
        gameMode: GameMode.bluff,
        random: Random(7),
      );
      final chars = CharacterSetsData.dragonAndThroneSet.characters;
      c.selectPendingPick(chars[0]);
      c.confirmSecretPick();
      c.proceedFromPrivacyCurtain();
      c.selectPendingPick(chars[1]);
      c.confirmSecretPick();
      c.proceedFromPrivacyCurtain();

      // P1 arms bluff and ends turn
      c.armBluff();
      expect(c.isBluffArmedThisTurn, isTrue);
      c.endTurn();
      c.proceedFromPrivacyCurtain();

      // P2 calls bluff -> P2 wins immediately!
      expect(c.currentPlayer, 2);
      c.callBluff();
      expect(c.phase, GamePhase.roundOver);
      expect(c.roundWinner, 2);
      expect(c.scoreP2, 1);
    });
  });

  group('PlayerStatsStore streak, coins, rivalry & coin unlock', () {
    test('tracks daily streak, earns coins, unlocks set with 150 coins, and logs rivalry', () {
      SharedPreferences.setMockInitialValues({});
      final store = PlayerStatsStore();
      expect(store.coins, 60);

      store.recordDailyResult(
        date: DateTime(2026, 12, 28),
        won: true,
        questionsUsed: 3,
      );
      expect(store.dailyStreak, 1);
      expect(store.coins, 110);

      store.recordDailyResult(
        date: DateTime(2026, 12, 29),
        won: true,
        questionsUsed: 2,
      );
      expect(store.dailyStreak, 2);
      expect(store.coins, 160);
      expect(store.fastestWinQuestions, 2);

      // Unlock PRO set with 150 coins
      expect(store.unlockSetWithCoins('basketball_stars'), isTrue);
      expect(store.isSetUnlockedWithCoins('basketball_stars'), isTrue);
      expect(store.coins, 10);

      // Record 2-player rivalry
      store.recordTwoPlayerRound(player1: 'ALİ', player2: 'AYŞE', winnerNum: 1);
      expect(store.rivalries.length, 1);
      expect(store.rivalries.first.p1Wins, 1);
    });
  });

  testWidgets('DailyMysteryScreen, SoloBotScreen, and StatsScreen render cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    final stats = PlayerStatsStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: DailyMysteryScreen(
          settings: settings,
          stats: stats,
          nowOverride: DateTime(2026, 12, 29),
        ),
      ),
    );
    expect(find.textContaining('GÜNÜN GİZEMİ'), findsWidgets);
    expect(find.text('SORU SOR (5)'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: SoloBotScreen(settings: settings, stats: stats),
      ),
    );
    expect(find.text("🤖 AKILLI BOT'A KARŞI"), findsOneWidget);
    expect(find.text('ÇAYLAK (+25🪙)'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: StatsScreen(stats: stats),
      ),
    );
    expect(find.text('🏆 REKABET KARNESİ'), findsWidgets);
    expect(find.text('ALTIN BAKİYE'), findsOneWidget);
  });
}
