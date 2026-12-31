import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A thin progress bar that fills the available width.
class CortlandProgressBar extends StatefulWidget {
  const CortlandProgressBar({super.key, this.value, this.height = 5, this.semanticLabel});

  /// From 0 to 1. Null means that the progress is unknown: the bar keeps moving.
  final double? value;
  final double height;
  final String? semanticLabel;

  @override
  State<CortlandProgressBar> createState() => _CortlandProgressBarState();
}

class _CortlandProgressBarState extends State<CortlandProgressBar> with SingleTickerProviderStateMixin {
  static const _movingWidth = 0.3;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(CortlandProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.value != null) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final value = widget.value?.clamp(0.0, 1.0);
    return Semantics(
      label: widget.semanticLabel,
      value: value == null ? null : '${(value * 100).round()}%',
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.height / 2),
          child: CustomPaint(
            size: Size(double.infinity, widget.height),
            painter: _BarPainter(value, _controller, theme.switchOff, theme.accent),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.value, this.animation, this.track, this.fill) : super(repaint: value == null ? animation : null);

  final double? value;
  final Animation<double> animation;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = track);
    const moving = _CortlandProgressBarState._movingWidth;
    final (start, end) = switch (value) {
      final value? => (0.0, value),
      null => (animation.value * (1 + moving) - moving, animation.value * (1 + moving)),
    };
    canvas.drawRRect(
      RRect.fromLTRBR(start * size.width, 0, end * size.width, size.height, Radius.circular(size.height / 2)),
      Paint()..color = fill,
    );
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) =>
      value != oldDelegate.value || track != oldDelegate.track || fill != oldDelegate.fill;
}
