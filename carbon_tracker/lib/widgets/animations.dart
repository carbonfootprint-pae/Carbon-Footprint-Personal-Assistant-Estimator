import 'package:flutter/material.dart';

/// Animates a numeric value from a starting point to [value] over
/// [duration]. Use for CO₂ numbers, percentages, and other data
/// readouts. The final displayed value is rounded to [decimals]
/// (default 0).
class CountUp extends StatelessWidget {
  final double value;
  final double from;
  final Duration duration;
  final TextStyle? style;
  final int decimals;
  final String suffix;
  final String prefix;

  const CountUp({
    super.key,
    required this.value,
    this.from = 0,
    this.duration = const Duration(milliseconds: 600),
    this.style,
    this.decimals = 0,
    this.suffix = '',
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        final shown = decimals == 0
            ? v.round().toString()
            : v.toStringAsFixed(decimals);
        return Text('$prefix$shown$suffix', style: style);
      },
    );
  }
}

/// Fades + slides a child into place. Direction is bottom-to-top.
class FadeInSlide extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final double slideDistance;

  const FadeInSlide({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 400),
    this.delay = Duration.zero,
    this.slideDistance = 0.05,
  });

  @override
  State<FadeInSlide> createState() => _FadeInSlideState();
}

class _FadeInSlideState extends State<FadeInSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, widget.slideDistance),
          end: Offset.zero,
        ).animate(CurvedAnimation(
            parent: _controller, curve: Curves.easeOutCubic)),
        child: widget.child,
      ),
    );
  }
}

/// Wraps a list of children in staggered [FadeInSlide]s. Use to
/// cascade cards or rows into view.
class StaggeredChildren extends StatelessWidget {
  final List<Widget> children;
  final Duration stagger;
  final Duration baseDelay;
  final Duration itemDuration;

  const StaggeredChildren({
    super.key,
    required this.children,
    this.stagger = const Duration(milliseconds: 50),
    this.baseDelay = Duration.zero,
    this.itemDuration = const Duration(milliseconds: 400),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++)
          FadeInSlide(
            delay: baseDelay + stagger * i,
            duration: itemDuration,
            child: children[i],
          ),
      ],
    );
  }
}

/// Subtle press-scale feedback for buttons. Wraps a child in a
/// tap-detector that scales to 0.96 on pointer-down and back to
/// 1.0 on pointer-up.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double pressedScale;

  const PressScale({
    super.key,
    required this.child,
    this.onPressed,
    this.pressedScale = 0.96,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onPressed,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
