import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

/// Pure-Dart 8-bit chiptune WAV synthesizer & SFX player.
/// Generates authentic retro square-wave sounds in memory (zero external MP3 assets).
class RetroAudio {
  RetroAudio._();

  static final AudioPlayer _player = AudioPlayer();
  static bool enabled = true;

  static final Uint8List _clickWav = _synthNotes(const [(680, 35), (880, 30)]);
  static final Uint8List _flipWav = _synthNotes(const [(440, 35), (290, 40)]);
  static final Uint8List _selectWav = _synthNotes(const [(523, 45), (784, 55)]);
  static final Uint8List _winWav = _synthNotes(const [
    (523, 75),
    (659, 75),
    (784, 75),
    (1046, 160),
  ]);
  static final Uint8List _loseWav = _synthNotes(const [
    (330, 90),
    (247, 90),
    (196, 150),
  ]);

  static Future<void> _play(Uint8List bytes) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {
      // Safe no-op in headless test environments or muted browser autoplay
    }
  }

  static void playClick() => _play(_clickWav);
  static void playFlip() => _play(_flipWav);
  static void playSelect() => _play(_selectWav);
  static void playWin() => _play(_winWav);
  static void playLose() => _play(_loseWav);

  /// Generates a 16-bit mono 22050Hz PCM WAV buffer from (frequencyHz, durationMs) pairs.
  static Uint8List _synthNotes(List<(double, int)> notes) {
    const sampleRate = 22050;
    final samples = <int>[];

    for (final (freq, ms) in notes) {
      final count = (sampleRate * ms / 1000).round();
      final period = sampleRate / freq;
      for (int i = 0; i < count; i++) {
        // Gentle decay envelope per note for authentic chiptune crispness
        final env = 1.0 - (i / count) * 0.45;
        final isHigh = (i % period) < (period / 2);
        final val = ((isHigh ? 1 : -1) * 7500 * env).round().clamp(-32767, 32767);
        samples.add(val);
      }
    }

    final dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);

    void writeStr(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeStr(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // PCM format
    buffer.setUint16(22, 1, Endian.little); // mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    buffer.setUint16(32, 2, Endian.little); // block align
    buffer.setUint16(34, 16, Endian.little); // bits per sample
    writeStr(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  /// Exposed for unit testing WAV synthesis validity.
  static Uint8List debugClickWav() => _clickWav;
}
