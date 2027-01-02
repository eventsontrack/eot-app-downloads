import 'dart:ui';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Shared native-rendered frosted-glass chrome for iOS and macOS.
class EotFrostedSurface extends StatelessWidget {
  const EotFrostedSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 24,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: reduceMotion ? 10 : 18,
            sigmaY: reduceMotion ? 10 : 18,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xB85E5C66),
                  Color(0xA43B3944),
                  Color(0xC51C1A23),
                ],
                stops: [0, .52, 1],
              ),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Colors.white.withValues(alpha: .38),
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The five-destination iOS tab capsule using EOT's shared glass material.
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
    return EotFrostedSurface(
      margin: const EdgeInsets.fromLTRB(9, 9, 9, 7),
      padding: const EdgeInsets.all(5),
      radius: 36,
      child: Row(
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
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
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
            splashColor: EotTheme.purple.withValues(alpha: .13),
            highlightColor: Colors.white.withValues(alpha: .04),
            hoverColor: EotTheme.purple.withValues(alpha: .08),
            focusColor: EotTheme.purple.withValues(alpha: .15),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 7),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0x44FFFFFF), Color(0x1AFFFFFF)],
                      )
                    : null,
                color: selected ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(28),
                border: selected
                    ? Border.all(color: Colors.white.withValues(alpha: .25), width: .8)
                    : Border.all(color: Colors.transparent, width: .8),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ]
                    : const [],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? destination.$2 : destination.$1,
                    color: selected ? EotTheme.purple : EotTheme.silver.withValues(alpha: .76),
                    size: 20,
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      destination.$3,
                      maxLines: 1,
                      style: TextStyle(
                        color: selected ? EotTheme.silver : EotTheme.muted,
                        fontSize: 9,
                        letterSpacing: -.1,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      ),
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


/// A macOS desktop navigation rail with the same smoky glass and recessed
/// selected capsule as the iOS glass bar, adapted for a Mac window.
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
    return SizedBox(
      width: 116,
      child: EotFrostedSurface(
        margin: const EdgeInsets.fromLTRB(9, 12, 8, 12),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
        radius: 30,
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            for (var index = 0; index < _destinations.length; index++)
              Expanded(
                child: _GlassRailDestination(
                  destination: _destinations[index],
                  selected: selectedIndex == index,
                  onTap: () => onDestinationSelected(index),
                ),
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
    required this.onTap,
  });

  final (IconData, IconData, String) destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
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
            splashColor: EotTheme.purple.withValues(alpha: .13),
            highlightColor: Colors.white.withValues(alpha: .04),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0x44FFFFFF), Color(0x1AFFFFFF)],
                      )
                    : null,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(
                  color: selected ? Colors.white.withValues(alpha: .25) : Colors.transparent,
                  width: .8,
                ),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? destination.$2 : destination.$1,
                    color: selected ? EotTheme.purple : EotTheme.silver.withValues(alpha: .76),
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      destination.$3,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? EotTheme.silver : EotTheme.muted,
                        fontSize: 10,
                        height: 1.15,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      ),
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
