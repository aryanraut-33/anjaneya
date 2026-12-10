import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/anjaneya_tokens.dart';

/// Major anatomical muscle groups illuminated on the 3D Workouts sculpt.
enum MuscleGroup {
  neutral,
  chest,
  shoulders,
  back,
  biceps,
  triceps,
  core,
  quads,
  hamstrings,
  calves,
}

extension MuscleGroupLabel on MuscleGroup {
  String get displayName => switch (this) {
        MuscleGroup.neutral => '',
        MuscleGroup.chest => 'CHEST',
        MuscleGroup.shoulders => 'SHOULDERS',
        MuscleGroup.back => 'BACK',
        MuscleGroup.biceps => 'BICEPS',
        MuscleGroup.triceps => 'TRICEPS',
        MuscleGroup.core => 'CORE',
        MuscleGroup.quads => 'QUADS',
        MuscleGroup.hamstrings => 'GLUTES & HAMS',
        MuscleGroup.calves => 'CALVES',
      };
}

/// Maps logged [WorkoutSet] entries into normalized `[0.0, 1.0]` activation
/// intensities per [MuscleGroup] so the 3D sculpt glows in burnished gold
/// proportional to the day's training focus.
class MuscleVolumeMapper {
  static Map<MuscleGroup, double> fromSets(List<WorkoutSet> sets) {
    final scores = <MuscleGroup, double>{};

    void add(MuscleGroup group, double weight) {
      scores[group] = (scores[group] ?? 0) + weight;
    }

    for (final set in sets) {
      final name = set.exerciseName.toLowerCase();
      var matched = false;

      if (name.contains('incline') &&
          (name.contains('press') || name.contains('bench'))) {
        add(MuscleGroup.chest, 1.0);
        add(MuscleGroup.shoulders, 0.55);
        add(MuscleGroup.triceps, 0.40);
        matched = true;
      } else if (name.contains('bench') ||
          name.contains('chest') ||
          name.contains('pec') ||
          name.contains('fly') ||
          name.contains('push up') ||
          name.contains('pushup') ||
          name.contains('dip')) {
        add(MuscleGroup.chest, 1.0);
        add(MuscleGroup.triceps, 0.45);
        add(MuscleGroup.shoulders, 0.35);
        matched = true;
      }

      if (name.contains('overhead') ||
          name.contains('shoulder') ||
          name.contains('military') ||
          name.contains('arnold') ||
          name.contains('lateral raise') ||
          name.contains('front raise') ||
          name.contains('rear delt') ||
          name.contains('face pull') ||
          name.contains('shrug')) {
        add(MuscleGroup.shoulders, 1.0);
        if (name.contains('press')) add(MuscleGroup.triceps, 0.35);
        if (name.contains('face pull') || name.contains('rear')) {
          add(MuscleGroup.back, 0.40);
        }
        matched = true;
      }

      if (name.contains('pulldown') ||
          name.contains('pull down') ||
          name.contains('pull up') ||
          name.contains('pullup') ||
          name.contains('chin up') ||
          name.contains('chinup') ||
          name.contains('row') ||
          name.contains('lat')) {
        add(MuscleGroup.back, 1.0);
        add(MuscleGroup.biceps, 0.50);
        matched = true;
      }

      if (name.contains('deadlift') || name.contains('rdl')) {
        add(MuscleGroup.back, 0.85);
        add(MuscleGroup.hamstrings, 1.0);
        add(MuscleGroup.core, 0.40);
        matched = true;
      }

      if (name.contains('squat') ||
          name.contains('leg press') ||
          name.contains('lunge') ||
          name.contains('split squat') ||
          name.contains('leg extension') ||
          name.contains('hack')) {
        add(MuscleGroup.quads, 1.0);
        add(MuscleGroup.hamstrings, 0.45);
        add(MuscleGroup.core, 0.35);
        matched = true;
      }

      if (name.contains('leg curl') ||
          name.contains('hamstring') ||
          name.contains('hip thrust') ||
          name.contains('glute')) {
        add(MuscleGroup.hamstrings, 1.0);
        matched = true;
      }

      if (name.contains('calf') || name.contains('calves')) {
        add(MuscleGroup.calves, 1.0);
        matched = true;
      }

      if (name.contains('bicep') ||
          name.contains('hammer curl') ||
          name.contains('preacher') ||
          (name.contains('curl') && !name.contains('leg'))) {
        add(MuscleGroup.biceps, 1.0);
        matched = true;
      }

      if (name.contains('tricep') ||
          name.contains('pushdown') ||
          name.contains('push down') ||
          name.contains('skull') ||
          name.contains('kickback')) {
        add(MuscleGroup.triceps, 1.0);
        matched = true;
      }

      if (name.contains('plank') ||
          name.contains('crunch') ||
          name.contains('ab ') ||
          name.contains('abs') ||
          name.contains('leg raise') ||
          name.contains('russian twist')) {
        add(MuscleGroup.core, 1.0);
        matched = true;
      }

      if (!matched) {
        add(MuscleGroup.core, 0.5);
      }
    }

    if (scores.isEmpty) return const {};

    // Scale gently so 1 set glows clearly (0.55) and 3+ sets reach full gold (1.0)
    return scores.map(
      (group, raw) => MapEntry(group, (0.35 + raw * 0.24).clamp(0.0, 1.0)),
    );
  }
}

/// Interactive matte-obsidian & burnished-gold 3D anatomical sculpt card
/// tucked cleanly into the Workouts screen. Drag to rotate 360°.
class MuscleSculpt3dCard extends StatefulWidget {
  const MuscleSculpt3dCard({
    super.key,
    required this.sets,
  });

  final List<WorkoutSet> sets;

  @override
  State<MuscleSculpt3dCard> createState() => _MuscleSculpt3dCardState();
}

class _MuscleSculpt3dCardState extends State<MuscleSculpt3dCard>
    with SingleTickerProviderStateMixin {
  double _yaw = 0.28; // Slight 3/4 editorial hero angle
  double _pitch = 0.08;
  bool _showingBack = false;

  late final AnimationController _flipCtrl;
  double _flipStartYaw = 0.28;
  double _flipTargetYaw = 0.28;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        final t = Curves.easeOutCubic.transform(_flipCtrl.value);
        setState(() {
          _yaw = _flipStartYaw + (_flipTargetYaw - _flipStartYaw) * t;
        });
      });
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  void _toggleFrontBack() {
    _showingBack = !_showingBack;
    _flipStartYaw = _yaw;
    _flipTargetYaw = _showingBack ? math.pi + 0.28 : 0.28;
    _flipCtrl.forward(from: 0);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_flipCtrl.isAnimating) {
      _flipCtrl.stop();
    }
    setState(() {
      _yaw += details.delta.dx * 0.014;
      _pitch = (_pitch - details.delta.dy * 0.008).clamp(-0.42, 0.42);
      final normalized = (_yaw % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);
      _showingBack = normalized > math.pi * 0.5 && normalized < math.pi * 1.5;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activations = MuscleVolumeMapper.fromSets(widget.sets);
    final activeLabels = activations.entries
        .where((e) => e.key != MuscleGroup.neutral && e.value >= 0.45)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final summaryLine = activeLabels.isEmpty
        ? 'DRAG TO ROTATE · 3D SCULPT'
        : activeLabels.take(3).map((e) => e.key.displayName).join(' · ');

    return Container(
      height: 214,
      decoration: BoxDecoration(
        color: AnjaneyaColors.surface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
        border: Border.all(color: AnjaneyaColors.hairline, width: 0.9),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Soft obsidian studio vignette behind the sculpt
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.15),
                  radius: 0.92,
                  colors: [
                    Color(0xFF191A22),
                    Color(0xFF0C0D11),
                    Color(0xFF08090C),
                  ],
                  stops: [0.0, 0.58, 1.0],
                ),
              ),
            ),
          ),
          // Interactive 3D canvas
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: _onPanUpdate,
              child: CustomPaint(
                painter: _MuscleSculpt3dPainter(
                  yaw: _yaw,
                  pitch: _pitch,
                  activations: activations,
                ),
              ),
            ),
          ),
          // Minimal top-left eyebrow
          Positioned(
            left: AnjaneyaSpace.md,
            top: 12,
            child: IgnorePointer(
              child: Text(
                'MUSCLE FOCUS',
                style: AnjaneyaTypography.microLabel.copyWith(
                  color: AnjaneyaColors.textSubtle,
                ),
              ),
            ),
          ),
          // Minimal Front / Back flip button
          Positioned(
            right: 12,
            top: 8,
            child: InkWell(
              onTap: _toggleFrontBack,
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AnjaneyaColors.surfaceElevated.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                  border: Border.all(color: AnjaneyaColors.glassBorder),
                ),
                child: Text(
                  _showingBack ? 'BACK' : 'FRONT',
                  style: AnjaneyaTypography.microLabel.copyWith(
                    fontSize: 9.5,
                    color: AnjaneyaColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          // Quiet bottom active-muscle readout
          Positioned(
            left: AnjaneyaSpace.md,
            right: AnjaneyaSpace.md,
            bottom: 10,
            child: IgnorePointer(
              child: Text(
                summaryLine,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 10,
                  color: activeLabels.isEmpty
                      ? AnjaneyaColors.textSubtle
                      : AnjaneyaColors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pure-Dart 3D Parametric Anatomical Sculpt Engine
// -----------------------------------------------------------------------------

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _Vec3 operator -(_Vec3 o) => _Vec3(x - o.x, y - o.y, z - o.z);

  _Vec3 cross(_Vec3 o) => _Vec3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  double dot(_Vec3 o) => x * o.x + y * o.y + z * o.z;

  _Vec3 normalized() {
    final len = math.sqrt(x * x + y * y + z * z);
    if (len < 1e-6) return const _Vec3(0, 0, 1);
    return _Vec3(x / len, y / len, z / len);
  }
}

class _Tri {
  const _Tri(this.a, this.b, this.c, this.group);

  final int a;
  final int b;
  final int c;
  final MuscleGroup group;
}

class _SculptMesh {
  _SculptMesh._(this.vertices, this.triangles);

  final List<_Vec3> vertices;
  final List<_Tri> triangles;

  static final _SculptMesh instance = _buildAnatomicalFigure();

  static _SculptMesh _buildAnatomicalFigure() {
    final verts = <_Vec3>[];
    final tris = <_Tri>[];

    void addEllipsoid({
      required double cx,
      required double cy,
      required double cz,
      required double rx,
      required double ry,
      required double rz,
      required MuscleGroup group,
      int latSteps = 7,
      int lonSteps = 12,
      double tiltZ = 0.0,
    }) {
      final baseIndex = verts.length;
      final cosT = math.cos(tiltZ);
      final sinT = math.sin(tiltZ);

      for (var i = 0; i <= latSteps; i++) {
        final v = i / latSteps;
        final phi = v * math.pi;
        final sinPhi = math.sin(phi);
        final cosPhi = math.cos(phi);

        for (var j = 0; j <= lonSteps; j++) {
          final u = j / lonSteps;
          final theta = u * 2 * math.pi;
          final lx = rx * sinPhi * math.cos(theta);
          final ly = ry * cosPhi;
          final lz = rz * sinPhi * math.sin(theta);

          final rxX = lx * cosT - ly * sinT;
          final rxY = lx * sinT + ly * cosT;
          verts.add(_Vec3(cx + rxX, cy + rxY, cz + lz));
        }
      }

      final stride = lonSteps + 1;
      for (var i = 0; i < latSteps; i++) {
        for (var j = 0; j < lonSteps; j++) {
          final p0 = baseIndex + i * stride + j;
          final p1 = p0 + 1;
          final p2 = p0 + stride;
          final p3 = p2 + 1;
          if (i != 0) tris.add(_Tri(p0, p2, p1, group));
          if (i != latSteps - 1) tris.add(_Tri(p1, p2, p3, group));
        }
      }
    }

    // Y axis: negative = top (head), positive = bottom (feet)
    // Z axis: positive = front (anterior), negative = back (posterior)

    // Head & Neck (sculpted neutral obsidian)
    addEllipsoid(
      cx: 0,
      cy: -1.16,
      cz: 0.02,
      rx: 0.16,
      ry: 0.21,
      rz: 0.18,
      group: MuscleGroup.neutral,
      latSteps: 8,
      lonSteps: 12,
    );
    addEllipsoid(
      cx: 0,
      cy: -0.92,
      cz: 0.0,
      rx: 0.095,
      ry: 0.12,
      rz: 0.095,
      group: MuscleGroup.neutral,
      latSteps: 5,
      lonSteps: 10,
    );

    // Core inner torso chassis
    addEllipsoid(
      cx: 0,
      cy: -0.45,
      cz: -0.02,
      rx: 0.30,
      ry: 0.42,
      rz: 0.18,
      group: MuscleGroup.neutral,
      latSteps: 8,
      lonSteps: 14,
    );

    // Chest (Left & Right Pectorals)
    for (final side in const [-1.0, 1.0]) {
      addEllipsoid(
        cx: side * 0.155,
        cy: -0.57,
        cz: 0.125,
        rx: 0.165,
        ry: 0.145,
        rz: 0.11,
        group: MuscleGroup.chest,
        tiltZ: side * 0.12,
      );
    }

    // Shoulders (Left & Right Deltoid Caps)
    for (final side in const [-1.0, 1.0]) {
      addEllipsoid(
        cx: side * 0.39,
        cy: -0.66,
        cz: 0.01,
        rx: 0.145,
        ry: 0.145,
        rz: 0.135,
        group: MuscleGroup.shoulders,
      );
    }

    // Upper Back & Lats (V-taper posterior)
    addEllipsoid(
      cx: 0,
      cy: -0.74,
      cz: -0.09,
      rx: 0.24,
      ry: 0.13,
      rz: 0.11,
      group: MuscleGroup.back,
    );
    for (final side in const [-1.0, 1.0]) {
      addEllipsoid(
        cx: side * 0.185,
        cy: -0.50,
        cz: -0.12,
        rx: 0.17,
        ry: 0.26,
        rz: 0.115,
        group: MuscleGroup.back,
        tiltZ: -side * 0.16,
      );
    }

    // Core / Abs (anterior abdominal wall)
    addEllipsoid(
      cx: 0,
      cy: -0.18,
      cz: 0.11,
      rx: 0.195,
      ry: 0.24,
      rz: 0.11,
      group: MuscleGroup.core,
    );

    // Pelvis / Waist base
    addEllipsoid(
      cx: 0,
      cy: 0.08,
      cz: 0.0,
      rx: 0.25,
      ry: 0.16,
      rz: 0.165,
      group: MuscleGroup.neutral,
    );

    // Arms: Biceps (anterior), Triceps (posterior), Forearms (neutral)
    for (final side in const [-1.0, 1.0]) {
      addEllipsoid(
        cx: side * 0.455,
        cy: -0.37,
        cz: 0.045,
        rx: 0.092,
        ry: 0.20,
        rz: 0.085,
        group: MuscleGroup.biceps,
        tiltZ: side * 0.08,
      );
      addEllipsoid(
        cx: side * 0.465,
        cy: -0.38,
        cz: -0.055,
        rx: 0.092,
        ry: 0.205,
        rz: 0.088,
        group: MuscleGroup.triceps,
        tiltZ: side * 0.08,
      );
      addEllipsoid(
        cx: side * 0.515,
        cy: -0.03,
        cz: 0.02,
        rx: 0.072,
        ry: 0.22,
        rz: 0.072,
        group: MuscleGroup.neutral,
        tiltZ: side * 0.06,
      );
    }

    // Legs: Quads (anterior), Glutes & Hamstrings (posterior), Calves (lower)
    for (final side in const [-1.0, 1.0]) {
      // Glutes
      addEllipsoid(
        cx: side * 0.135,
        cy: 0.14,
        cz: -0.115,
        rx: 0.135,
        ry: 0.145,
        rz: 0.125,
        group: MuscleGroup.hamstrings,
      );
      // Quads
      addEllipsoid(
        cx: side * 0.15,
        cy: 0.46,
        cz: 0.05,
        rx: 0.125,
        ry: 0.30,
        rz: 0.115,
        group: MuscleGroup.quads,
        tiltZ: -side * 0.03,
      );
      // Hamstrings
      addEllipsoid(
        cx: side * 0.15,
        cy: 0.48,
        cz: -0.055,
        rx: 0.115,
        ry: 0.29,
        rz: 0.105,
        group: MuscleGroup.hamstrings,
        tiltZ: -side * 0.03,
      );
      // Lower shin (neutral)
      addEllipsoid(
        cx: side * 0.155,
        cy: 0.96,
        cz: 0.02,
        rx: 0.078,
        ry: 0.27,
        rz: 0.078,
        group: MuscleGroup.neutral,
      );
      // Calves (posterior)
      addEllipsoid(
        cx: side * 0.155,
        cy: 0.92,
        cz: -0.048,
        rx: 0.088,
        ry: 0.20,
        rz: 0.085,
        group: MuscleGroup.calves,
      );
    }

    return _SculptMesh._(verts, tris);
  }
}

class _ProjectedTri {
  const _ProjectedTri(this.ax, this.ay, this.bx, this.by, this.cx, this.cy, this.depth, this.color);

  final double ax;
  final double ay;
  final double bx;
  final double by;
  final double cx;
  final double cy;
  final double depth;
  final Color color;
}

class _MuscleSculpt3dPainter extends CustomPainter {
  const _MuscleSculpt3dPainter({
    required this.yaw,
    required this.pitch,
    required this.activations,
  });

  final double yaw;
  final double pitch;
  final Map<MuscleGroup, double> activations;

  static final _Vec3 _keyLight = const _Vec3(-0.45, -0.55, 0.70).normalized();
  static final _Vec3 _rimLight = const _Vec3(0.65, -0.25, -0.72).normalized();

  @override
  void paint(Canvas canvas, Size size) {
    final mesh = _SculptMesh.instance;
    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    final cx = size.width / 2;
    final cy = size.height * 0.49;
    final scale = size.height * 0.34;
    const cameraDist = 4.2;

    // Subtle grounded obsidian studio shadow ring
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.84),
        width: scale * 1.18,
        height: scale * 0.24,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0x88000000),
            const Color(0x00000000),
          ],
        ).createShader(
          Rect.fromCenter(
            center: Offset(cx, size.height * 0.84),
            width: scale * 1.2,
            height: scale * 0.26,
          ),
        ),
    );

    // Transform all vertices once
    final transformed = List<_Vec3>.generate(mesh.vertices.length, (i) {
      final v = mesh.vertices[i];
      // Yaw around Y
      final x1 = v.x * cosY + v.z * sinY;
      final z1 = -v.x * sinY + v.z * cosY;
      // Pitch around X
      final y2 = v.y * cosP - z1 * sinP;
      final z2 = v.y * sinP + z1 * cosP;
      return _Vec3(x1, y2, z2);
    }, growable: false);

    final projected = <_ProjectedTri>[];

    for (final tri in mesh.triangles) {
      final va = transformed[tri.a];
      final vb = transformed[tri.b];
      final vc = transformed[tri.c];

      final ab = vb - va;
      final ac = vc - va;
      final normal = ab.cross(ac).normalized();

      // Backface cull: only draw faces pointing toward camera (+Z)
      if (normal.z <= -0.05) continue;

      final za = cameraDist - va.z;
      final zb = cameraDist - vb.z;
      final zc = cameraDist - vc.z;
      final pa = scale * cameraDist / za;
      final pb = scale * cameraDist / zb;
      final pc = scale * cameraDist / zc;

      final ax = cx + va.x * pa;
      final ay = cy + va.y * pa;
      final bx = cx + vb.x * pb;
      final by = cy + vb.y * pb;
      final cx2 = cx + vc.x * pc;
      final cy2 = cy + vc.y * pc;

      final depth = (va.z + vb.z + vc.z) / 3.0;

      // Studio 3-point clay + gold rim shading
      final diffuse = math.max(0.0, normal.dot(_keyLight));
      final rim = math.pow(1.0 - normal.z.clamp(0.0, 1.0), 2.2).toDouble();
      final backRim = math.max(0.0, normal.dot(_rimLight)) * 0.35;

      final intensity = activations[tri.group] ?? 0.0;

      // Base matte obsidian clay
      var r = 24.0 + diffuse * 34.0 + rim * 22.0 + backRim * 26.0;
      var g = 25.0 + diffuse * 35.0 + rim * 19.0 + backRim * 22.0;
      var b = 31.0 + diffuse * 40.0 + rim * 16.0 + backRim * 16.0;

      // Burnished-gold activation glow for worked muscle groups
      if (intensity > 0.01) {
        final goldDiffuse = 0.38 + diffuse * 0.62 + rim * 0.25;
        final gr = 212.0 * goldDiffuse;
        final gg = 175.0 * goldDiffuse;
        final gb = 122.0 * goldDiffuse;
        r = r + (gr - r) * intensity;
        g = g + (gg - g) * intensity;
        b = b + (gb - b) * intensity;
      }

      final color = Color.fromARGB(
        255,
        r.round().clamp(0, 255),
        g.round().clamp(0, 255),
        b.round().clamp(0, 255),
      );

      projected.add(_ProjectedTri(ax, ay, bx, by, cx2, cy2, depth, color));
    }

    // Painter's algorithm: draw back-to-front
    projected.sort((a, b) => a.depth.compareTo(b.depth));

    final paint = Paint()..style = PaintingStyle.fill;
    for (final t in projected) {
      paint.color = t.color;
      final path = Path()
        ..moveTo(t.ax, t.ay)
        ..lineTo(t.bx, t.by)
        ..lineTo(t.cx, t.cy)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MuscleSculpt3dPainter oldDelegate) {
    return oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.activations != activations;
  }
}
