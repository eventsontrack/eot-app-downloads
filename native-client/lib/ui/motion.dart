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


/// One-shot entrance motion for newly inserted content. Stable keys keep an
/// existing event from replaying its entrance when live catalogue data refreshes.
class EotReveal extends StatefulWidget {
  const EotReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.distance = 10,
    this.beginScale = .988,
  });

  final Widget child;
  final Duration duration;
  final double distance;
  final double beginScale;

  @override
  State<EotReveal> createState() => _EotRevealState();
}

class _EotRevealState extends State<EotReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;
  late Animation<double> _scale;
  bool? _motionAllowed;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _configureAnimations();
  }

  void _configureAnimations() {
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: Offset(0, widget.distance / 300),
      end: Offset.zero,
    ).animate(curve);
    _scale = Tween<double>(begin: widget.beginScale, end: 1).animate(curve);
  }

  @override
  void didUpdateWidget(covariant EotReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration ||
        oldWidget.distance != widget.distance ||
        oldWidget.beginScale != widget.beginScale) {
      _controller.duration = widget.duration;
      _configureAnimations();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowed = !MediaQuery.of(context).disableAnimations;
    if (_motionAllowed == allowed) return;
    _motionAllowed = allowed;
    if (allowed) {
      if (_controller.value == 0) _controller.forward();
    } else {
      _controller.stop();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) => FadeTransition(
          key: const ValueKey('eot-reveal-fade'),
          opacity: _opacity,
          child: SlideTransition(
            key: const ValueKey('eot-reveal-slide'),
            position: _slide,
            child: ScaleTransition(
              key: const ValueKey('eot-reveal-scale'),
              scale: _scale,
              child: child,
            ),
          ),
        ),
      );
}
