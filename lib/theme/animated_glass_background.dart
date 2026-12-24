import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// The canvas every screen floats on.
///
/// A near-black blue/purple gradient with four slowly drifting blobs (blue,
/// indigo, purple and pink) painted as soft radial gradients. The motion is
/// slow on purpose: the glass on top needs visible color behind it for the
/// blur to read, but nothing should compete with the content.
///
/// [vibrancy] (0 = calm, 1 = fully awake) brightens and enlarges the blobs. The
/// Home screen turns it up while a focus session is running, and the change is
/// tweened so the background swells instead of snapping.
class AnimatedGlassBackground extends StatefulWidget {
  const AnimatedGlassBackground({
    super.key,
    this.animate = true,
    this.vibrancy = 0,
  });

  /// Set to false to freeze the blobs (useful in tests and screenshots).
  final bool animate;

  /// How vivid the blobs are, from 0 (calm) to 1 (vibrant).
  final double vibrancy;

  @override
  State<AnimatedGlassBackground> createState() =>
      _AnimatedGlassBackgroundState();
}

class _AnimatedGlassBackgroundState extends State<AnimatedGlassBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 36),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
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
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: 0,
          end: widget.vibrancy.clamp(0.0, 1.0).toDouble(),
        ),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOut,
        builder: (BuildContext context, double vibrancy, Widget? child) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) {
              return CustomPaint(
                painter: _BlobPainter(
                  progress: _controller.value,
                  vibrancy: vibrancy,
                ),
                child: child,
              );
            },
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  const _BlobPainter({required this.progress, required this.vibrancy});

  /// Loops from 0 to 1.
  final double progress;

  /// 0 for the calm canvas, 1 when a session is running.
  final double vibrancy;

  /// Colour energy multiplier: 0.78 when calm, ~1.28 when fully vibrant.
  double get _energy => 0.78 + 0.5 * vibrancy;

  /// Blobs swell a little as they brighten.
  double get _spread => 0.94 + 0.12 * vibrancy;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final Rect rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = AppColors.background.createShader(rect),
    );

    final double turn = progress * 2 * math.pi;

    _paintBlob(
      canvas,
      size,
      color: AppColors.blobBlue,
      center: Alignment(math.cos(turn) * 0.55, math.sin(turn * 0.8) - 0.62),
      radiusFactor: 0.66 * _spread,
      opacity: 0.55 * _energy,
    );
    _paintBlob(
      canvas,
      size,
      color: AppColors.blobPurple,
      center: Alignment(
        math.sin(turn * 0.7 + 1.2) * 0.72,
        math.cos(turn * 0.9) * 0.45 + 0.05,
      ),
      radiusFactor: 0.58 * _spread,
      opacity: 0.5 * _energy,
    );
    _paintBlob(
      canvas,
      size,
      color: AppColors.blobPink,
      center: Alignment(
        math.cos(turn * 0.85 + 2.4) * 0.62,
        math.sin(turn * 0.6 + 0.6) * 0.6 + 0.55,
      ),
      radiusFactor: 0.52 * _spread,
      opacity: 0.42 * _energy,
    );
    _paintBlob(
      canvas,
      size,
      color: AppColors.blobIndigo,
      center: Alignment(
        math.sin(turn + 3.1) * 0.4,
        math.cos(turn * 1.1) * 0.32,
      ),
      radiusFactor: 0.46 * _spread,
      opacity: 0.38 * _energy,
    );
  }

  void _paintBlob(
    Canvas canvas,
    Size size, {
    required Color color,
    required Alignment center,
    required double radiusFactor,
    required double opacity,
  }) {
    final Offset position = center.alongSize(size);
    final double radius = size.shortestSide * radiusFactor;
    final Rect blobRect = Rect.fromCircle(center: position, radius: radius);

    canvas.drawCircle(
      position,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
          stops: const <double>[0.0, 1.0],
        ).createShader(blobRect),
    );
  }

  @override
  bool shouldRepaint(covariant _BlobPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.vibrancy != vibrancy;
}
