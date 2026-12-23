import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

// A bounded, critically damped spring. Normalize the sample end so the
// layout settles at the exact original pixels when the transition completes.
class PortalSpringCurve extends Curve {
  const PortalSpringCurve();
  static final _spring = SpringSimulation(
    const SpringDescription(mass: 1, stiffness: 400, damping: 40),
    0,
    1,
    0,
  );
  static final _end = _spring.x(.4);
  @override
  double transformInternal(double t) => _spring.x(.4 * t) / _end;
}

const portalSpring = PortalSpringCurve();

class PortalReveal extends StatelessWidget {
  const PortalReveal({
    super.key,
    required this.animation,
    required this.child,
    this.start = 0,
    this.end = 1,
    this.dx = 0,
    this.dy = 0,
    this.minimumOpacity = .78,
  });
  final Animation<double> animation;
  final Widget child;
  final double start, end, dx, dy, minimumOpacity;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final trailing = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final time = ((animation.value - start) / (end - start)).clamp(
          0.0,
          1.0,
        );
        final remaining = 1 - portalSpring.transform(time);
        return Transform.translate(
          offset: Offset(dx * trailing * remaining, dy * remaining),
          child:
              minimumOpacity == 1
                  ? child
                  : Opacity(
                    opacity: 1 - (1 - minimumOpacity) * remaining,
                    child: child,
                  ),
        );
      },
    );
  }
}
