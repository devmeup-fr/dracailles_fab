import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Falling snowflakes, meant as a seasonal flourish for losing life. Give
/// it a new [trigger] value (e.g. a tick counter bumped on every life
/// loss) to add another batch of flakes - repeated losses pile more
/// flakes on top of whatever's already falling, rather than cutting that
/// off to restart from zero.
///
/// This widget's own identity must stay STABLE in its parent - always
/// present, never conditionally added/removed or re-keyed by the caller.
/// It used to be swapped in and out of the host's Stack (gated behind an
/// `if` and re-keyed on every trigger change), which meant a life loss
/// during an active long-press (itself a GestureDetector living in a
/// sibling slot of that same Stack) kept discarding and recreating a
/// slot in that Stack every 500ms - disrupting the ongoing gesture
/// recognizer badly enough that the long-press's own onLongPressEnd/
/// onLongPressCancel never fired, leaving its repeat Timer running
/// forever. Now the parent renders this widget unconditionally and it
/// manages its own flakes entirely internally (via didUpdateWidget), so
/// repeated triggers only ever touch this widget's own internal list,
/// never its parent's Stack.
class SnowfallBurstWidget extends StatefulWidget {
  final Object trigger;
  // How many "lots" of flakes this particular trigger is worth - e.g. a
  // held long-press's bigger -5 life steps pass 5 here, for a flurry 5x
  // as thick as a single -1 tap's.
  final int flakeMultiplier;

  const SnowfallBurstWidget({
    super.key,
    required this.trigger,
    this.flakeMultiplier = 1,
  });

  @override
  State<SnowfallBurstWidget> createState() => _SnowfallBurstWidgetState();
}

class _SnowfallBurstWidgetState extends State<SnowfallBurstWidget> {
  static const _flakesPerLot = 10;
  // A sustained long-press keeps adding batches every 500ms (each already
  // several lots thick) - this caps the list so it can't grow without
  // bound if someone just holds it.
  static const _maxFlakes = 150;

  final List<_FlakeSpec> _flakes = [];
  int _nextId = 0;

  @override
  void didUpdateWidget(covariant SnowfallBurstWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) {
      _addBurst(widget.flakeMultiplier.clamp(1, 10));
    }
  }

  void _addBurst(int lots) {
    final random = math.Random();
    setState(() {
      for (var i = 0; i < _flakesPerLot * lots; i++) {
        _flakes.add(_FlakeSpec(
          id: _nextId++,
          startX: random.nextDouble(),
          size: 10.0 + random.nextDouble() * 14,
          delay: Duration(milliseconds: random.nextInt(250)),
          duration: Duration(milliseconds: 900 + random.nextInt(500)),
          drift: (random.nextDouble() - 0.5) * 40,
        ));
      }
      if (_flakes.length > _maxFlakes) {
        _flakes.removeRange(0, _flakes.length - _maxFlakes);
      }
    });
  }

  void _removeFlake(int id) {
    if (!mounted) return;
    setState(() => _flakes.removeWhere((f) => f.id == id));
  }

  @override
  Widget build(BuildContext context) {
    if (_flakes.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      // The LayoutBuilder lives here, wrapping the Stack from outside - not
      // inside each _Snowflake's own build(). A LayoutBuilder is a
      // RenderObjectWidget in its own right, so nesting one between a Stack
      // and a Positioned (as each _Snowflake used to do internally) breaks
      // Positioned's "direct child of Stack" requirement: the ParentData it
      // sets never reaches RenderStack, and every flake silently collapses
      // onto the same top-left spot instead of spreading across the tile.
      child: LayoutBuilder(builder: (context, constraints) {
        return Stack(
          children: _flakes.map((flake) {
            return _Snowflake(
              key: ValueKey(flake.id),
              areaWidth: constraints.maxWidth,
              areaHeight: constraints.maxHeight,
              spec: flake,
              onDone: () => _removeFlake(flake.id),
            );
          }).toList(),
        );
      }),
    );
  }
}

class _FlakeSpec {
  final int id;
  final double startX; // Fraction (0..1) of the available width.
  final double size;
  final Duration delay;
  final Duration duration;
  final double drift; // Horizontal wobble added over the fall.

  _FlakeSpec({
    required this.id,
    required this.startX,
    required this.size,
    required this.delay,
    required this.duration,
    required this.drift,
  });
}

class _Snowflake extends StatefulWidget {
  final double areaWidth;
  final double areaHeight;
  final _FlakeSpec spec;
  final VoidCallback onDone;

  const _Snowflake({
    super.key,
    required this.areaWidth,
    required this.areaHeight,
    required this.spec,
    required this.onDone,
  });

  @override
  State<_Snowflake> createState() => _SnowflakeState();
}

class _SnowflakeState extends State<_Snowflake> {
  bool _falling = false;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _delayTimer = Timer(widget.spec.delay, () {
      if (mounted) setState(() => _falling = true);
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.spec.startX * widget.areaWidth;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: _falling ? 1 : 0),
      duration: widget.spec.duration,
      curve: Curves.easeIn,
      // Only the real (post-delay) animation reaching its end should
      // report done - the very first build's own 0-to-0 "animation" (built
      // before the delay flips _falling to true) completes too, but always
      // before _falling has had a chance to become true, since the delay
      // (<=250ms) is always shorter than the fall duration (>=900ms).
      onEnd: () {
        if (_falling) widget.onDone();
      },
      builder: (context, t, child) {
        return Positioned(
          left: left + widget.spec.drift * t,
          top: t * widget.areaHeight,
          child: Opacity(
            opacity: (1 - t).clamp(0.0, 1.0),
            child: Text(
              '❄',
              style: TextStyle(
                fontSize: widget.spec.size,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ),
        );
      },
    );
  }
}
