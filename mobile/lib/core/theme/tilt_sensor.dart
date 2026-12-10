import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'anjaneya_tokens.dart';

/// Normalized phone tilt vector in `[-1.0, 1.0]` along X (left/right) and
/// Y (up/down), streamed from Android's hardware gravity/accelerometer sensor.
class TiltVector {
  const TiltVector(this.x, this.y);

  static const TiltVector zero = TiltVector(0, 0);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is TiltVector && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Shared lazy hardware tilt stream that cleanly degrades to [TiltVector.zero]
/// on platforms/tests without the Android sensor channel.
class TiltSensorHub {
  TiltSensorHub._();

  static const EventChannel _channel = EventChannel('dev.anjaneya/tilt_sensor');
  static final ValueNotifier<TiltVector> notifier =
      ValueNotifier<TiltVector>(TiltVector.zero);

  static StreamSubscription<dynamic>? _sub;
  static int _activeSubscribers = 0;

  static void retain() {
    _activeSubscribers++;
    if (_sub != null) return;
    try {
      _sub = _channel.receiveBroadcastStream().listen(
        (event) {
          if (event is List && event.length >= 2) {
            final nx = (event[0] as num).toDouble().clamp(-1.0, 1.0);
            final ny = (event[1] as num).toDouble().clamp(-1.0, 1.0);
            notifier.value = TiltVector(nx, ny);
          }
        },
        onError: (_) {
          // Silently degrade on devices or tests without sensor support.
        },
      );
    } on MissingPluginException {
      // Expected in widget tests and non-Android hosts.
    } catch (_) {
      // Ignore sensor init errors.
    }
  }

  static void release() {
    _activeSubscribers = math.max(0, _activeSubscribers - 1);
    if (_activeSubscribers == 0) {
      unawaited(_sub?.cancel());
      _sub = null;
      notifier.value = TiltVector.zero;
    }
  }
}

/// Wraps a hero or session card with a subtle, hardware-reactive burnished-gold
/// specular rim light, soft obsidian glass sheen, and whisper-quiet 3D micro-tilt.
class GyroMetallicSheen extends StatefulWidget {
  const GyroMetallicSheen({
    super.key,
    required this.child,
    this.borderRadius = AnjaneyaRadius.lg,
    this.maxTiltRadians = 0.028, // ~1.6 degrees
  });

  final Widget child;
  final double borderRadius;
  final double maxTiltRadians;

  @override
  State<GyroMetallicSheen> createState() => _GyroMetallicSheenState();
}

class _GyroMetallicSheenState extends State<GyroMetallicSheen> {
  @override
  void initState() {
    super.initState();
    TiltSensorHub.retain();
  }

  @override
  void dispose() {
    TiltSensorHub.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TiltVector>(
      valueListenable: TiltSensorHub.notifier,
      child: widget.child,
      builder: (context, tilt, child) {
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.00075)
          ..rotateX(-tilt.y * widget.maxTiltRadians)
          ..rotateY(tilt.x * widget.maxTiltRadians);

        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: Stack(
            children: [
              child!,
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _MetallicSheenPainter(
                      tilt: tilt,
                      radius: widget.borderRadius,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetallicSheenPainter extends CustomPainter {
  const _MetallicSheenPainter({
    required this.tilt,
    required this.radius,
  });

  final TiltVector tilt;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // 1. Subtle drifting obsidian-gold specular surface sheen
    final sheenCenter = Alignment(
      (tilt.x * 0.85).clamp(-0.95, 0.95),
      (-0.65 + tilt.y * 0.55).clamp(-0.95, 0.95),
    );
    final surfacePaint = Paint()
      ..shader = RadialGradient(
        center: sheenCenter,
        radius: 1.15,
        colors: [
          AnjaneyaColors.accent.withValues(alpha: 0.09),
          const Color(0x0AFFFFFF),
          const Color(0x00000000),
        ],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, surfacePaint);

    // 2. Razor-thin metallic rim light whose bright edge glides along the top
    final angle = math.atan2(tilt.y - 0.6, tilt.x + 0.25);
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(angle),
        colors: [
          AnjaneyaColors.accent.withValues(alpha: 0.42),
          const Color(0x28F4F3EE),
          const Color(0x08FFFFFF),
          const Color(0x06FFFFFF),
          AnjaneyaColors.accent.withValues(alpha: 0.42),
        ],
        stops: const [0.0, 0.14, 0.42, 0.82, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect.deflate(0.5), borderPaint);
  }

  @override
  bool shouldRepaint(covariant _MetallicSheenPainter oldDelegate) {
    return oldDelegate.tilt != tilt || oldDelegate.radius != radius;
  }
}
