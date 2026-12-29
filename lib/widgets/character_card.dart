import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/character.dart';
import '../services/retro_audio.dart';
import '../theme/retro_theme.dart';
import 'pixel_avatar.dart';

/// 3D Y-axis flipping Guess Who character card.
/// - Front face: 16x16 PixelAvatar + uppercase name.
/// - Back face (eliminated): retro dark-cream closed card with terracotta X.
/// - Strictly sharp corners (no borderRadius), 2px charcoal border, 2px hard shadow.
class CharacterCard extends StatefulWidget {
  final Character character;
  final bool isEliminated;
  final bool isSelected;
  final VoidCallback onTap;
  final bool enableHaptics;

  const CharacterCard({
    super.key,
    required this.character,
    this.isEliminated = false,
    this.isSelected = false,
    required this.onTap,
    this.enableHaptics = true,
  });

  @override
  State<CharacterCard> createState() => _CharacterCardState();
}

class _CharacterCardState extends State<CharacterCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _flipAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.isEliminated ? 1.0 : 0.0,
    );
    _flipAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void didUpdateWidget(covariant CharacterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isEliminated != widget.isEliminated) {
      if (widget.isEliminated) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (widget.enableHaptics) {
          HapticFeedback.selectionClick();
        }
        RetroAudio.playFlip();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _flipAnim,
        builder: (context, _) {
          final angle = _flipAnim.value * math.pi;
          final showBack = angle > (math.pi / 2);

          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0022)
            ..rotateY(angle);

          return Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildBackFace(),
                  )
                : _buildFrontFace(),
          );
        },
      ),
    );
  }

  Widget _buildFrontFace() {
    final bg = widget.isSelected ? RetroColors.mustard : RetroColors.creamLight;
    final borderColor =
        widget.isSelected ? RetroColors.terracotta : RetroColors.charcoal;

    return Container(
      decoration: RetroTheme.pixelBox(
        color: bg,
        borderColor: borderColor,
        borderWidth: widget.isSelected ? 3 : 2,
        shadowOffset: 2,
      ),
      padding: const EdgeInsets.all(4),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: RetroColors.charcoal, width: 1.5),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final side = math.min(constraints.maxWidth, constraints.maxHeight);
                  return Center(
                    child: PixelAvatar(
                      character: widget.character,
                      size: side,
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.character.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackFace() {
    return Container(
      decoration: RetroTheme.pixelBox(
        color: RetroColors.creamDark,
        borderColor: RetroColors.charcoal,
        borderWidth: 2,
        shadowOffset: 1,
      ),
      padding: const EdgeInsets.all(4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: RetroColors.charcoal,
                border: Border.all(color: RetroColors.charcoal, width: 1.5),
              ),
              child: const Center(
                child: Icon(
                  Icons.close,
                  color: RetroColors.terracotta,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.character.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: RetroColors.charcoalMuted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hold-to-peek secret card button with smooth 3D Y-axis flip reveal.
/// Shows "?" mystery face normally; while pressed and held, flips 180deg to
/// reveal the current player's secret character. Immediately hides on release.
class HoldToPeekSecretCard extends StatefulWidget {
  final Character secretCharacter;
  final bool enableHaptics;

  const HoldToPeekSecretCard({
    super.key,
    required this.secretCharacter,
    this.enableHaptics = true,
  });

  @override
  State<HoldToPeekSecretCard> createState() => _HoldToPeekSecretCardState();
}

class _HoldToPeekSecretCardState extends State<HoldToPeekSecretCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _flipAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _flipAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reveal() {
    if (widget.enableHaptics) {
      HapticFeedback.mediumImpact();
    }
    _controller.forward();
  }

  void _hide() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _reveal(),
      onPointerUp: (_) => _hide(),
      onPointerCancel: (_) => _hide(),
      child: AnimatedBuilder(
        animation: _flipAnim,
        builder: (context, _) {
          final angle = _flipAnim.value * math.pi;
          final isRevealed = angle > (math.pi / 2);

          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0025)
            ..rotateY(angle);

          return Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: isRevealed
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildRevealed(),
                  )
                : _buildMystery(),
          );
        },
      ),
    );
  }

  Widget _buildMystery() {
    return Container(
      width: 68,
      height: 68,
      decoration: RetroTheme.pixelBox(
        color: RetroColors.creamDark,
        borderWidth: 2,
        shadowOffset: 2,
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '?',
            style: TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
              height: 1.0,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'BASILI TUT',
            style: TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealed() {
    return Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(2),
      decoration: RetroTheme.pixelBox(
        color: RetroColors.mustard,
        borderColor: RetroColors.terracotta,
        borderWidth: 2,
        shadowOffset: 2,
      ),
      child: Column(
        children: [
          Expanded(
            child: PixelAvatar(
              character: widget.secretCharacter,
              size: 46,
            ),
          ),
          Text(
            widget.secretCharacter.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 7,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
