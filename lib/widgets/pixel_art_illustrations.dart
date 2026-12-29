import 'package:material_ui/material_ui.dart';
import '../theme/retro_theme.dart';

/// Shared helper painter that renders an ASCII pixel matrix with isAntiAlias = false.
class _AsciiPixelPainter extends CustomPainter {
  final List<String> rows;
  final Map<String, Color> palette;

  const _AsciiPixelPainter({
    required this.rows,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final h = rows.length;
    final w = rows.first.length;
    final px = size.width / w;
    final py = size.height / h;
    final paint = Paint()
      ..isAntiAlias = false
      ..style = PaintingStyle.fill;

    for (int y = 0; y < h; y++) {
      final row = rows[y];
      for (int x = 0; x < w; x++) {
        final ch = row[x];
        final color = palette[ch];
        if (color == null) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(
            (x * px).floorToDouble(),
            (y * py).floorToDouble(),
            ((x + 1) * px).ceilToDouble() - (x * px).floorToDouble(),
            ((y + 1) * py).ceilToDouble() - (y * py).floorToDouble(),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AsciiPixelPainter oldDelegate) => false;
}

/// Splash Screen Detective Mascot with magnifying glass & '?' bubble.
class PixelDetectiveMascot extends StatelessWidget {
  final double size;

  const PixelDetectiveMascot({super.key, this.size = 112});

  static const _rows = [
    '..........oooooo',
    '.........oWWWWWo',
    '....oooo.oWoooWo',
    '..ooBBBBooWWoWWo',
    '.oBBBBBBBooWWWo.',
    '.oooooooooo.oWo.',
    '..oSSSSSSo...o..',
    '..oSoSSoSo......',
    '..oSSSSSoooo....',
    '...oSSSooCCoo...',
    '..ooBBooCWWCo...',
    '.oBBBBBoCWWCo...',
    '.oBBmBBooCCoo...',
    '.oBBBBBo.ooBo...',
    '.oBBBBBo...oo...',
    '..ooooo.........',
  ];

  static const _palette = {
    'o': RetroColors.charcoal,
    'W': RetroColors.creamLight,
    'B': Color(0xFF7B5335),
    'S': Color(0xFFF3CFAF),
    'C': Color(0xFFC7DDE3),
    'm': RetroColors.mustard,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _AsciiPixelPainter(rows: _rows, palette: _palette),
      ),
    );
  }
}

/// Onboarding & Setup illustration: 2 pixel characters passing a phone.
class PixelPassPlayIllustration extends StatelessWidget {
  final double width;
  final double height;

  const PixelPassPlayIllustration({
    super.key,
    this.width = 160,
    this.height = 100,
  });

  static const _rows = [
    '....ooooo............ooooo....',
    '...oKKKKKo..........oKKKKKo...',
    '...oKKKKKo....o.....oKKKKKo...',
    '...oSSSSSo...oWo...oKSSSSSKo..',
    '...oSoSoSo..oWWWo..oKSoSoSKo..',
    '...oSSSSSo..oWMWo..oKSSSSSKo..',
    '....ooooo...oWWWo...oKSSSKo...',
    '..ooNNNNNoo..ooo..ooTTTTTTToo.',
    '.oNNNNNNNNNoo...ooTTTTTTTTTTo.',
    '.oNNNNNNNNNo.....oTTTTTTTTTTo.',
    '.oNNNNNNNNNo.....oTTTTTTTTTTo.',
    '..ooooooooo.......oooooooooo..',
  ];

  static const _palette = {
    'o': RetroColors.charcoal,
    'K': RetroColors.charcoal,
    'S': Color(0xFFF3CFAF),
    'W': RetroColors.creamLight,
    'M': RetroColors.mustard,
    'N': Color(0xFF3E566E),
    'T': RetroColors.terracotta,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: const CustomPaint(
        painter: _AsciiPixelPainter(rows: _rows, palette: _palette),
      ),
    );
  }
}

/// Paywall & Victory pixel crown.
class PixelCrownIllustration extends StatelessWidget {
  final double size;

  const PixelCrownIllustration({super.key, this.size = 72});

  static const _rows = [
    '.......oo.......',
    '..oo..oMMo..oo..',
    '.oMMo.oMMo.oMMo.',
    '.oMMooMMMMooMMo.',
    '.oMMMMMMMMMMMMo.',
    '..oMMTMMMMTMMo..',
    '..oMMMMMMMMMMo..',
    '..oDDDDDDDDDDo..',
    '..oooooooooooo..',
  ];

  static const _palette = {
    'o': RetroColors.charcoal,
    'M': RetroColors.mustard,
    'D': Color(0xFFC4922B),
    'T': RetroColors.terracotta,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * (9 / 16),
      child: const CustomPaint(
        painter: _AsciiPixelPainter(rows: _rows, palette: _palette),
      ),
    );
  }
}

/// Crisp pixel padlock icon for PRO sets & paywall.
class PixelLockIcon extends StatelessWidget {
  final double size;

  const PixelLockIcon({super.key, this.size = 32});

  static const _rows = [
    '...oooooo...',
    '..oWWooWWo..',
    '..oWo..oWo..',
    '..oWo..oWo..',
    '.oooooooooo.',
    '.oMMMMMMMMo.',
    '.oMMMooMMMo.',
    '.oMMMooMMMo.',
    '.oMMMMoMMMo.',
    '.oMMMMMMMMo.',
    '.oooooooooo.',
  ];

  static const _palette = {
    'o': RetroColors.charcoal,
    'W': RetroColors.creamLight,
    'M': RetroColors.mustard,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _AsciiPixelPainter(rows: _rows, palette: _palette),
      ),
    );
  }
}
