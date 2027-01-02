import 'dart:ui';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Shared native-rendered frosted-glass chrome for iOS and macOS.
class EotFrostedSurface extends StatefulWidget {
  const EotFrostedSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.radius = 24,
    this.sweepToken,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final int? sweepToken;

  @override
  State<EotFrostedSurface> createState() => _EotFrostedSurfaceState();
}

class _EotFrostedSurfaceState extends State<EotFrostedSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheenController;
  bool? _motionAllowed;

  @override
  void initState() {
    super.initState();
    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1280),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.of(context);
    final allowed = !media.disableAnimations && !media.highContrast;
    if (_motionAllowed == allowed) return;
    _motionAllowed = allowed;
    if (allowed) {
      // A single soft reflection on entry/selection avoids a permanently
      // ticking glass layer and remains friendly to battery and test settling.
      _sheenController.forward(from: 0);
    } else {
      _sheenController.stop();
      _sheenController.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant EotFrostedSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sweepToken != widget.sweepToken &&
        _motionAllowed == true) {
      _sheenController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _sheenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reduceMotion = media.disableAnimations;
    final highContrast = media.highContrast;
    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 24,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: highContrast ? 0 : reduceMotion ? 10 : 18,
            sigmaY: highContrast ? 0 : reduceMotion ? 10 : 18,
          ),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: highContrast
                        ? const [
                            Color(0xFF34313D),
                            Color(0xFF24212B),
                            Color(0xFF17151D),
                          ]
                        : const [
                            Color(0xB85E5C66),
                            Color(0xA43B3944),
                            Color(0xC51C1A23),
                          ],
                    stops: [0, .52, 1],
                  ),
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: highContrast ? .72 : .38),
                    width: 1,
                  ),
                ),
                child: widget.child,
              ),
              if (!reduceMotion && !highContrast)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      key: const ValueKey('eot-glass-sheen'),
                      animation: _sheenController,
                      builder: (context, child) {
                        final progress = Curves.easeInOutSine.transform(_sheenController.value);
                        return Align(
                          alignment: Alignment(-1.35 + progress * 2.7, 0),
                          child: FractionallySizedBox(
                            widthFactor: .30,
                            heightFactor: 1,
                            child: Transform.rotate(
                              angle: -.16,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0),
                                      Colors.white.withValues(alpha: .105),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                    stops: const [0, .5, 1],
                                  ),
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

BoxDecoration _selectedGlassCapsule() => BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x55FFFFFF), Color(0x27FFFFFF), Color(0x12FFFFFF)],
      ),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: Colors.white.withValues(alpha: .30), width: .85),
      boxShadow: const [
        BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3)),
        BoxShadow(color: Color(0x16FFFFFF), blurRadius: 8, spreadRadius: -3, offset: Offset(0, -1)),
      ],
    );

/// The five-destination iOS capsule. The active glass segment glides between
/// slots with a spring-eased alignment transition rather than being redrawn.
class EotGlassBottomNavigation extends StatelessWidget {
  const EotGlassBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = [
    (Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
    (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved'),
    (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'Achievements'),
    (Icons.campaign_outlined, Icons.campaign_rounded, 'Updates'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final index = selectedIndex.clamp(0, _destinations.length - 1);
    final alignment = -1 + (2 * (index + .5) / _destinations.length);
    return EotFrostedSurface(
      key: const ValueKey('eot-ios-glass-nav'),
      sweepToken: index,
      margin: const EdgeInsets.fromLTRB(9, 9, 9, 7),
      padding: const EdgeInsets.all(5),
      radius: 36,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              key: const ValueKey('eot-glass-indicator-align'),
              alignment: Alignment(alignment, 0),
              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 430),
              curve: Curves.easeOutBack,
              child: FractionallySizedBox(
                widthFactor: 1 / _destinations.length,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
                  child: Container(
                    key: const ValueKey('eot-glass-selected-indicator'),
                    constraints: const BoxConstraints.expand(),
                    decoration: _selectedGlassCapsule(),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var index = 0; index < _destinations.length; index++)
                Expanded(
                  child: _GlassDestination(
                    destination: _destinations[index],
                    selected: selectedIndex == index,
                    reduceMotion: reduceMotion,
                    onTap: () => onDestinationSelected(index),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassDestination extends StatelessWidget {
  const _GlassDestination({
    required this.destination,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final (IconData, IconData, String) destination;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 230);
    final icon = selected ? destination.$2 : destination.$1;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.$3,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(28),
            splashColor: EotTheme.purple.withValues(alpha: .16),
            highlightColor: Colors.white.withValues(alpha: .05),
            hoverColor: EotTheme.purple.withValues(alpha: .08),
            focusColor: EotTheme.purple.withValues(alpha: .15),
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: .72, end: 1).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Icon(
                      icon,
                      key: ValueKey(icon),
                      color: selected ? EotTheme.purple : EotTheme.silver.withValues(alpha: .76),
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      color: selected ? EotTheme.silver : EotTheme.muted,
                      fontSize: 9,
                      letterSpacing: -.1,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(destination.$3, maxLines: 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A macOS desktop navigation rail with the same moving glass capsule,
/// specular entry sweep and selected-state animation as the iOS bottom bar.
class EotGlassNavigationRail extends StatelessWidget {
  const EotGlassNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = [
    (Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
    (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved'),
    (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'Achievements'),
    (Icons.campaign_outlined, Icons.campaign_rounded, 'Updates'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final index = selectedIndex.clamp(0, _destinations.length - 1);
    final alignment = -1 + (2 * (index + .5) / _destinations.length);
    return SizedBox(
      width: 116,
      child: EotFrostedSurface(
        key: const ValueKey('eot-macos-glass-nav'),
        sweepToken: index,
        margin: const EdgeInsets.fromLTRB(9, 12, 8, 12),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
        radius: 30,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                key: const ValueKey('eot-glass-rail-indicator-align'),
                alignment: Alignment(0, alignment),
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                child: FractionallySizedBox(
                  heightFactor: 1 / _destinations.length,
                  widthFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 3),
                    child: Container(
                      key: const ValueKey('eot-glass-rail-selected-indicator'),
                      constraints: const BoxConstraints.expand(),
                      decoration: _selectedGlassCapsule(),
                    ),
                  ),
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                for (var index = 0; index < _destinations.length; index++)
                  Expanded(
                    child: _GlassRailDestination(
                      destination: _destinations[index],
                      selected: selectedIndex == index,
                      reduceMotion: reduceMotion,
                      onTap: () => onDestinationSelected(index),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassRailDestination extends StatelessWidget {
  const _GlassRailDestination({
    required this.destination,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final (IconData, IconData, String) destination;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 230);
    final icon = selected ? destination.$2 : destination.$1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.$3,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            splashColor: EotTheme.purple.withValues(alpha: .16),
            highlightColor: Colors.white.withValues(alpha: .05),
            hoverColor: EotTheme.purple.withValues(alpha: .08),
            focusColor: EotTheme.purple.withValues(alpha: .15),
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: .72, end: 1).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Icon(
                      icon,
                      key: ValueKey(icon),
                      color: selected ? EotTheme.purple : EotTheme.silver.withValues(alpha: .76),
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        color: selected ? EotTheme.silver : EotTheme.muted,
                        fontSize: 10,
                        height: 1.15,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      ),
                      child: Text(destination.$3, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
