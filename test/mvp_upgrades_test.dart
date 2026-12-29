import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:piksel_kim/screens/custom_set_creator_screen.dart';
import 'package:piksel_kim/services/pixelizer_service.dart';
import 'package:piksel_kim/services/retro_audio.dart';
import 'package:piksel_kim/state/app_settings.dart';
import 'package:piksel_kim/state/custom_sets_store.dart';
import 'package:piksel_kim/theme/retro_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PixelizerService 32x32 converter', () {
    test('converts a rectangular photo into a crisp 32x32 PNG when filter enabled', () {
      final source = img.Image(width: 120, height: 80);
      img.fill(source, color: img.ColorRgb8(214, 73, 51));
      final rawPng = Uint8List.fromList(img.encodePng(source));

      final pixelated = PixelizerService.processPhoto(
        rawPng,
        pixelFilterEnabled: true,
        gridSize: 32,
      );
      expect(pixelated, isNotNull);
      final decoded = img.decodePng(pixelated!);
      expect(decoded, isNotNull);
      expect(decoded!.width, 32);
      expect(decoded.height, 32);

      final unpixelated = PixelizerService.processPhoto(
        rawPng,
        pixelFilterEnabled: false,
      );
      final decodedOrig = img.decodePng(unpixelated!);
      expect(decodedOrig!.width, 128);
      expect(decodedOrig.height, 128);
    });
  });

  group('RetroAudio 8-bit WAV synthesizer', () {
    test('produces a valid RIFF WAVE header and PCM payload', () {
      final wav = RetroAudio.debugClickWav();
      expect(wav.length, greaterThan(44));
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    });
  });

  group('Persistent AppSettings & CustomSetsStore', () {
    test('persists AppSettings values across instances', () async {
      SharedPreferences.setMockInitialValues({});
      final s1 = AppSettings();
      await s1.load();
      s1.setSoundEffects(false);
      s1.unlockPro();
      s1.completeOnboarding();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final s2 = AppSettings();
      await s2.load();
      expect(s2.soundEffects, isFalse);
      expect(s2.isProUnlocked, isTrue);
      expect(s2.onboardingCompleted, isTrue);
    });

    test('persists CustomSetsStore sets with 32x32 PNG bytes', () async {
      SharedPreferences.setMockInitialValues({});
      final tinyImg = img.Image(width: 32, height: 32);
      img.fill(tinyImg, color: img.ColorRgb8(233, 180, 76));
      final pngBytes = Uint8List.fromList(img.encodePng(tinyImg));

      final store1 = CustomSetsStore();
      await store1.saveNewSet(
        title: 'BİZİM SINIF',
        characters: List.generate(
          24,
          (i) => CustomCharacterDraft(
            id: 'c_$i',
            name: 'ARKADAŞ $i',
            imageBytes: pngBytes,
          ),
        ),
      );
      expect(store1.characterSets.length, 1);

      final store2 = CustomSetsStore();
      await store2.load();
      expect(store2.characterSets.length, 1);
      expect(store2.characterSets.first.title, 'BİZİM SINIF');
      expect(store2.characterSets.first.characters.length, 24);
      expect(store2.characterSets.first.characters.first.imageBytes, isNotNull);
    });
  });

  testWidgets('CustomSetCreatorScreen auto-fills 24 characters and saves',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    final store = CustomSetsStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: RetroTheme.build(),
        home: CustomSetCreatorScreen(store: store, settings: settings),
      ),
    );

    expect(find.text('KENDİ SETİNİ YAP'), findsOneWidget);
    expect(find.text('OTOMATİK 32×32 PİKSEL FİLTRESİ'), findsOneWidget);

    await tester.tap(find.text("24'E TAMAMLA"));
    await tester.pumpAndSettle();
    expect(find.text('24/24'), findsOneWidget);

    await tester.tap(find.text('ÖZEL SETİ KAYDET ✓'));
    await tester.pumpAndSettle();
    expect(store.characterSets.length, 1);
  });
}
