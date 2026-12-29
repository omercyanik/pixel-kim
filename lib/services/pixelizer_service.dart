import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// On-device photo-to-32x32 pixel-art converter (zero API cost, instant).
class PixelizerService {
  PixelizerService._();

  /// Converts any normal gallery image (JPG/PNG/WebP) into a square 32x32 pixel-art PNG.
  /// When [pixelFilterEnabled] is false, returns a clean 128x128 square PNG instead.
  static Uint8List? processPhoto(
    Uint8List rawBytes, {
    bool pixelFilterEnabled = true,
    int gridSize = 32,
  }) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return null;

    // 1. Center square crop
    final side = decoded.width < decoded.height ? decoded.width : decoded.height;
    final offsetX = (decoded.width - side) ~/ 2;
    final offsetY = (decoded.height - side) ~/ 2;
    final cropped = img.copyCrop(
      decoded,
      x: offsetX,
      y: offsetY,
      width: side,
      height: side,
    );

    if (!pixelFilterEnabled) {
      final resized = img.copyResize(
        cropped,
        width: 128,
        height: 128,
        interpolation: img.Interpolation.linear,
      );
      return Uint8List.fromList(img.encodePng(resized));
    }

    // 2. Downscale to 32x32 with crisp color averaging
    final small = img.copyResize(
      cropped,
      width: gridSize,
      height: gridSize,
      interpolation: img.Interpolation.average,
    );

    // 3. Retro 24-color quantization for authentic handheld pixel-art vibe
    final quantized = img.quantize(
      small,
      numberOfColors: 24,
      method: img.QuantizeMethod.octree,
    );

    return Uint8List.fromList(img.encodePng(quantized));
  }
}
