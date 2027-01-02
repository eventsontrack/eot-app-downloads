import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/ui/motion.dart';

void main() {
  testWidgets('content card scales down briefly while pressed and respects reduced motion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: EotInteractiveScale(
              child: SizedBox(key: ValueKey('motion-child'), width: 120, height: 80),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('motion-child'))));
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.widget<AnimatedScale>(find.byKey(const ValueKey('eot-interactive-scale'))).scale, lessThan(1));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.widget<AnimatedScale>(find.byKey(const ValueKey('eot-interactive-scale'))).scale, 1);
  });

  testWidgets('content card motion is disabled when system reduce-motion is on', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: EotInteractiveScale(
              child: SizedBox(key: ValueKey('motion-child'), width: 120, height: 80),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('motion-child'))));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byKey(const ValueKey('eot-interactive-scale'))).scale, 1);
    await gesture.up();
  });
}


  testWidgets('new event entrance reveal fades, lifts and settles once', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EotReveal(
            key: ValueKey('reveal-event-1'),
            child: SizedBox(key: ValueKey('revealed-child'), width: 140, height: 80),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 80));
    final fade = tester.widget<FadeTransition>(find.byKey(const ValueKey('eot-reveal-fade')));
    expect(fade.opacity.value, lessThan(1));

    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<FadeTransition>(find.byKey(const ValueKey('eot-reveal-fade'))).opacity.value, 1);
  });

  testWidgets('entrance reveal is immediate with reduced motion enabled', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: EotReveal(
            child: SizedBox(key: ValueKey('reduced-motion-child'), width: 100, height: 60),
          ),
        ),
      ),
    );

    await tester.pump();
    expect(tester.widget<FadeTransition>(find.byKey(const ValueKey('eot-reveal-fade'))).opacity.value, 1);
  });
}
