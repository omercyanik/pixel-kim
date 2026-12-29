import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/retro_audio.dart';
import '../theme/retro_theme.dart';

/// Sharp-cornered retro handheld button with 2px border and hard 2px shadow.
class RetroButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;
  final bool expand;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final bool enableHaptics;

  const RetroButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor = RetroColors.mustard,
    this.textColor = RetroColors.charcoal,
    this.icon,
    this.expand = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    this.fontSize = 13,
    this.enableHaptics = true,
  });

  @override
  State<RetroButton> createState() => _RetroButtonState();
}

class _RetroButtonState extends State<RetroButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    final bg = disabled ? RetroColors.creamDark : widget.backgroundColor;
    final fg = disabled ? RetroColors.charcoalMuted : widget.textColor;

    final child = GestureDetector(
      onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
      onTapCancel: disabled ? null : () => setState(() => _pressed = false),
      onTapUp: disabled
          ? null
          : (_) {
              setState(() => _pressed = false);
              if (widget.enableHaptics) {
                HapticFeedback.lightImpact();
              }
              RetroAudio.playClick();
              widget.onPressed?.call();
            },
      child: Transform.translate(
        offset: _pressed ? const Offset(2, 2) : Offset.zero,
        child: Container(
          padding: widget.padding,
          decoration: RetroTheme.pixelBox(
            color: bg,
            borderWidth: 2,
            shadowOffset: _pressed ? 0 : 2,
          ),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: widget.fontSize + 3, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: const ['Consolas', 'monospace'],
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.w900,
                    color: fg,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.expand) {
      return SizedBox(width: double.infinity, child: child);
    }
    return child;
  }
}

/// Sharp square retro toggle switch (NO borderRadius).
class RetroToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const RetroToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 48,
        height: 24,
        padding: const EdgeInsets.all(2),
        decoration: RetroTheme.pixelBox(
          color: value ? RetroColors.mustard : RetroColors.creamDark,
          shadowOffset: 0,
        ),
        child: Align(
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 18,
            height: 16,
            decoration: RetroTheme.pixelBox(
              color: value ? RetroColors.creamLight : RetroColors.charcoal,
              shadowOffset: 0,
            ),
          ),
        ),
      ),
    );
  }
}

/// Retro handheld top bar with 3 pixel hearts and battery/time motif from the design sheets.
class RetroHandheldBar extends StatelessWidget {
  final String? rightText;

  const RetroHandheldBar({super.key, this.rightText});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: RetroColors.creamDark,
        border: Border(
          bottom: BorderSide(color: RetroColors.charcoal, width: 2),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.favorite, size: 12, color: RetroColors.terracotta),
          const SizedBox(width: 2),
          const Icon(Icons.favorite, size: 12, color: RetroColors.terracotta),
          const SizedBox(width: 2),
          const Icon(Icons.favorite, size: 12, color: RetroColors.charcoal),
          const Spacer(),
          const Icon(Icons.battery_full, size: 14, color: RetroColors.charcoal),
          const SizedBox(width: 4),
          Text(
            rightText ?? 'PİKSEL KİM?',
            style: const TextStyle(
              fontFamily: 'Courier',
              fontFamilyFallback: ['Consolas', 'monospace'],
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: RetroColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
