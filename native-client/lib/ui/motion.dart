import 'package:flutter/material.dart';

/// Light, platform-neutral depth feedback for tappable EOT content cards.
///
/// It does not own the tap action; its Listener observes pointer state while
/// the nested InkWell/GestureDetector continues to handle the real interaction.
class EotInteractiveScale extends StatefulWidget {
  const EotInteractiveScale({
    super.key,
    required this.child,
    this.pressedScale = .985,
    this.hoverScale = 1.008,
  });

  final Widget child;
  final double pressedScale;
  final double hoverScale;

  @override
  State<EotInteractiveScale> createState() => _EotInteractiveScaleState();
}

class _EotInteractiveScaleState extends State<EotInteractiveScale> {
  bool _pressed = false;
  bool _hovered = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _setHovered(bool value) {
    if (_hovered == value || !mounted) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final scale = reduceMotion
        ? 1.0
        : _pressed
            ? widget.pressedScale
            : _hovered
                ? widget.hoverScale
                : 1.0;
    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      cursor: SystemMouseCursors.click,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
          key: const ValueKey('eot-interactive-scale'),
          scale: scale,
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 145),
          curve: Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}
