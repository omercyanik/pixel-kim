import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piksel_kim/data/character_sets.dart';
import 'package:piksel_kim/screens/home_screen.dart';
import 'package:piksel_kim/screens/game_screen.dart';
import 'package:piksel_kim/state/app_settings.dart';
import 'package:piksel_kim/theme/retro_theme.dart';
import 'package:piksel_kim/widgets/character_card.dart';

void main() {
  testWidgets('HomeScreen displays sets, filters by category, and navigates to SetupScreen',
      (WidgetTester tester) async {
    final settings = AppSettings();
    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: HomeScreen(settings: settings),
      ),
    );

    expect(find.text('PİKSEL KİM?'), findsOneWidget);
    expect(find.text('16 SET • 384 KART'), findsOneWidget);
    expect(find.text('EJDERHA & TAHT'), findsOneWidget);

    // Filter to SPOR -> shows Basketball & Football
    await tester.tap(find.text('SPOR'));
    await tester.pumpAndSettle();
    expect(find.text('BASKETBOL YILDIZLARI'), findsOneWidget);
    expect(find.text('EJDERHA & TAHT'), findsNothing);

    // Filter to ÜCRETSİZ -> shows 3 free sets
    await tester.tap(find.text('ÜCRETSİZ'));
    await tester.pumpAndSettle();
    expect(find.text('EJDERHA & TAHT'), findsOneWidget);
    expect(find.text('SÜPER KAHRAMANLAR'), findsOneWidget);

    await tester.tap(find.text('EJDERHA & TAHT'));
    await tester.pumpAndSettle();

    expect(find.text('OYUNCU AYARLARI'), findsOneWidget);
    expect(find.text('OYUNA BAŞLA'), findsOneWidget);
  });

  testWidgets('GameScreen supports secret pick, privacy curtain, card flip, and hold-to-peek',
      (WidgetTester tester) async {
    final settings = AppSettings();
    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: GameScreen(
          characterSet: CharacterSetsData.dragonAndThroneSet,
          player1Name: 'ALİ',
          player2Name: 'AYŞE',
          bestOfRounds: 3,
          settings: settings,
        ),
      ),
    );

    // P1 secret pick
    expect(find.text('GİZLİ KARAKTERİNİ SEÇ!'), findsOneWidget);
    await tester.tap(find.text('RASTGELE SEÇ'));
    await tester.pump();
    await tester.tap(find.text('ONAYLA'));
    await tester.pumpAndSettle();

    // Privacy curtain for P2 pick
    expect(find.text('HAZIRIM • DEVAM ET'), findsOneWidget);
    await tester.tap(find.text('HAZIRIM • DEVAM ET'));
    await tester.pumpAndSettle();

    // P2 secret pick
    await tester.tap(find.text('RASTGELE SEÇ'));
    await tester.pump();
    await tester.tap(find.text('ONAYLA'));
    await tester.pumpAndSettle();

    // Privacy curtain for P1 turn
    await tester.tap(find.text('HAZIRIM • DEVAM ET'));
    await tester.pumpAndSettle();

    // On Game Board
    expect(find.text('24/24 KALAN'), findsOneWidget);
    expect(find.byType(HoldToPeekSecretCard), findsOneWidget);

    // Tap a character card to flip & eliminate
    await tester.tap(find.byType(CharacterCard).first);
    await tester.pumpAndSettle();
    expect(find.text('23/24 KALAN'), findsOneWidget);
  });
}
