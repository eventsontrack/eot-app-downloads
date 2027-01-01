import 'package:flutter/widgets.dart';

class EotContentFrame extends StatelessWidget {
  const EotContentFrame({
    super.key,
    required this.child,
    this.maxWidth = 1160,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
