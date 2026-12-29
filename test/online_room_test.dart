import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piksel_kim/data/character_sets.dart';
import 'package:piksel_kim/models/online_room.dart';
import 'package:piksel_kim/screens/online_lobby_screen.dart';
import 'package:piksel_kim/services/online_room_service.dart';
import 'package:piksel_kim/state/app_settings.dart';
import 'package:piksel_kim/theme/retro_theme.dart';

void main() {
  group('OnlineRoom serialization & room code', () {
    test('serializes and deserializes OnlineRoom with question history', () {
      const room = OnlineRoom(
        roomCode: '4821',
        setId: 'dragon_throne',
        bestOf: 3,
        phase: OnlineRoomPhase.playing,
        turn: 1,
        roundNumber: 2,
        p1Name: 'ALİ',
        p1SecretId: 'got_01',
        p1Score: 1,
        p1Ready: true,
        p2Name: 'AYŞE',
        p2SecretId: 'got_02',
        p2Score: 0,
        p2Ready: true,
        pendingQuestion: 'GÖZLÜKLÜ MÜ?',
        pendingAnswer: 'HAYIR',
        questionBy: 1,
        questionHistory: [
          QuestionLogEntry(
            askedBy: 1,
            question: 'SAKALLI MI?',
            answer: 'EVET',
          ),
        ],
      );

      final parsed = OnlineRoom.fromJson(room.toJson());
      expect(parsed.roomCode, '4821');
      expect(parsed.phase, OnlineRoomPhase.playing);
      expect(parsed.p1Score, 1);
      expect(parsed.p2Name, 'AYŞE');
      expect(parsed.questionHistory.length, 1);
      expect(parsed.questionHistory.first.answer, 'EVET');
      expect(parsed.isMatchOver, isFalse);
    });

    test('generates 4-digit numeric room codes', () {
      final service = OnlineRoomService(random: Random(7));
      for (int i = 0; i < 20; i++) {
        final code = service.generateRoomCode();
        expect(code.length, 4);
        expect(int.tryParse(code), inInclusiveRange(1000, 9999));
      }
    });
  });

  testWidgets('OnlineLobbyScreen renders Create & Join tabs cleanly',
      (WidgetTester tester) async {
    final settings = AppSettings();
    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: OnlineLobbyScreen(
          characterSet: CharacterSetsData.dragonAndThroneSet,
          settings: settings,
        ),
      ),
    );

    expect(find.text('2 TELEFON • ODA KODU'), findsOneWidget);
    expect(find.text('ODA KUR'), findsOneWidget);
    expect(find.text('ODAYA KATIL'), findsOneWidget);

    await tester.tap(find.text('ODAYA KATIL'));
    await tester.pumpAndSettle();
    expect(find.text('4 HANELİ ODA KODU'), findsOneWidget);
  });
}
