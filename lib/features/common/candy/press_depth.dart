import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;

/// Shared press behaviour of candy buttons and cards: the face sinks by
/// [depth] while pressed (90 ms) and its thickness shrinks to nothing.
class PressDepth extends StatefulWidget {
  final double depth;
  final VoidCallback? onTap;
  final Widget Function(double depth) builder;

  const PressDepth({super.key, required this.depth, required this.onTap, required this.builder});

  @override
  State<PressDepth> createState() => _PressDepthState();
}

class _PressDepthState extends State<PressDepth> {
  bool _down = false;

  void _set(bool down) {
    if (widget.onTap != null && down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final sunk = _down ? widget.depth : 0.0;
    // The face reacts on pointer down, before the tap is recognised.
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Debounced like flutter_tailwind's `.click`: a double tap must not open a page twice.
        onTap: widget.onTap == null ? null : () => Debouncer.instance.doubleClickCheck(widget.onTap),
        child: Padding(
          padding: EdgeInsets.only(bottom: widget.depth),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: sunk),
            duration: const Duration(milliseconds: 90),
            builder: (_, s, __) => Transform.translate(offset: Offset(0, s), child: widget.builder(widget.depth - s)),
          ),
        ),
      ),
    );
  }
}
