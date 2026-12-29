// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// The 2D floorplan editor and the 3D stage.
//
// Both widgets render a [Plan]: the 2D editor draws the plan view and lets a
// pointer draw corners and walls; the 3D stage projects the extruded quads
// through a perspective camera and paints them with a painter's sort. The
// renderers are dependency-free (CustomPaint) so the shared package stays
// light and both are testable without a GPU.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'plan_model.dart';
import 'text3d.dart';

/// The 2D floorplan editor.
///
/// In draw mode a tap adds a corner; in select mode a tap picks the nearest
/// corner. The widget is presentation plus the pure draw helpers; the owning
/// page holds the [Plan] and rebuilds it through [onPlanChanged].
class Floorplan2DEditor extends StatefulWidget {
  /// The plan to draw.
  final Plan plan;

  /// Called when the plan changes through an edit.
  final ValueChanged<Plan>? onPlanChanged;

  /// Whether a tap adds a corner (draw mode) or selects the nearest corner.
  final bool drawMode;

  /// The stroke colour of the plan outline.
  final Color lineColor;

  const Floorplan2DEditor({
    super.key,
    required this.plan,
    this.onPlanChanged,
    this.drawMode = true,
    this.lineColor = Colors.black87,
  });

  @override
  State<Floorplan2DEditor> createState() => _Floorplan2DEditorState();
}

class _Floorplan2DEditorState extends State<Floorplan2DEditor> {
  /// The scale from plan centimetres to logical pixels.
  static const double _scale = 0.25;

  Offset _toScreen(PlanPoint p, Size size) {
    final origin = Offset(size.width / 2, size.height / 2);
    return Offset(origin.dx + p.x * _scale, origin.dy + p.y * _scale);
  }

  PlanPoint _toPlan(Offset o, Size size) {
    final origin = Offset(size.width / 2, size.height / 2);
    return PlanPoint(
      (o.dx - origin.dx) / _scale,
      (o.dy - origin.dy) / _scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final plan = widget.plan;
            final point = _toPlan(details.localPosition, size);
            if (widget.drawMode) {
              // Add a corner; a click while two corners are drawn closes a
              // wall to the new corner when a wall already links the last two.
              final corners = <PlanPoint>[...plan.corners, point];
              widget.onPlanChanged?.call(
                Plan(
                  name: plan.name,
                  corners: corners,
                  walls: plan.walls,
                  rooms: plan.rooms,
                  items: plan.items,
                ),
              );
            } else {
              // Select mode: pick the nearest corner. The editor reports the
              // hit through the same callback with the plan unchanged, so the
              // host can highlight it; a press that hits no corner is ignored.
              if (plan.corners.isEmpty) return;
              var bestDistance = double.infinity;
              for (final corner in plan.corners) {
                final d = corner.distanceTo(point);
                if (d < bestDistance) bestDistance = d;
              }
              if (bestDistance > 60) return;
              widget.onPlanChanged?.call(plan);
            }
          },
          child: CustomPaint(
            size: size,
            painter: _Plan2DPainter(
              plan: widget.plan,
              lineColor: widget.lineColor,
              gridColor: scheme.outlineVariant,
              toScreen: (p) => _toScreen(p, size),
            ),
          ),
        );
      },
    );
  }
}

class _Plan2DPainter extends CustomPainter {
  final Plan plan;
  final Color lineColor;
  final Color gridColor;
  final Offset Function(PlanPoint) toScreen;

  _Plan2DPainter({
    required this.plan,
    required this.lineColor,
    required this.gridColor,
    required this.toScreen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    // A 1m grid in plan space.
    final step = 100.0;
    for (var x = -2000.0; x <= 2000.0; x += step) {
      final a = toScreen(PlanPoint(x, -2000));
      final b = toScreen(PlanPoint(x, 2000));
      canvas.drawLine(a, b, grid);
    }
    for (var y = -2000.0; y <= 2000.0; y += step) {
      final a = toScreen(PlanPoint(-2000, y));
      final b = toScreen(PlanPoint(2000, y));
      canvas.drawLine(a, b, grid);
    }

    final room = Paint()
      ..color = lineColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    for (final r in plan.rooms) {
      final path = Path();
      for (var i = 0; i < r.corners.length; i++) {
        final idx = r.corners[i];
        if (idx < 0 || idx >= plan.corners.length) continue;
        final p = toScreen(plan.corners[idx]);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, room);
    }

    final wall = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final w in plan.walls) {
      if (w.from < 0 ||
          w.from >= plan.corners.length ||
          w.to < 0 ||
          w.to >= plan.corners.length) {
        continue;
      }
      canvas.drawLine(
        toScreen(plan.corners[w.from]),
        toScreen(plan.corners[w.to]),
        wall,
      );
    }

    final corner = Paint()..color = lineColor;
    for (final c in plan.corners) {
      canvas.drawCircle(toScreen(c), 4, corner);
    }
  }

  @override
  bool shouldRepaint(covariant _Plan2DPainter oldDelegate) =>
      oldDelegate.plan != plan || oldDelegate.lineColor != lineColor;
}

/// The 3D stage: projects the extruded plan quads through a perspective
/// camera and paints them sorted back-to-front.
class Floorplan3DStage extends StatefulWidget {
  /// The plan to render.
  final Plan plan;

  /// The camera yaw in radians.
  final double yaw;

  /// The camera pitch in radians.
  final double pitch;

  /// The camera distance in centimetres.
  final double distance;

  /// The wall colour.
  final Color wallColor;

  /// The floor colour.
  final Color floorColor;

  /// The room labels the stage draws as sprites.
  final List<Text3D> labels;

  const Floorplan3DStage({
    super.key,
    required this.plan,
    this.yaw = 0.7,
    this.pitch = 0.6,
    this.distance = 1400,
    this.wallColor = const Color(0xFF9AA5B1),
    this.floorColor = const Color(0xFFD7C9B0),
    this.labels = const <Text3D>[],
  });

  @override
  State<Floorplan3DStage> createState() => _Floorplan3DStageState();
}

class _Floorplan3DStageState extends State<Floorplan3DStage> {
  double _yaw = 0;
  double _pitch = 0;

  @override
  void initState() {
    super.initState();
    _yaw = widget.yaw;
    _pitch = widget.pitch;
  }

  @override
  Widget build(BuildContext context) {
    final quads = FloorGeometry.build(widget.plan);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (d) {
        setState(() {
          _yaw += d.delta.dx / 200;
          _pitch = (_pitch + d.delta.dy / 200).clamp(-1.2, 1.2);
        });
      },
      child: CustomPaint(
        size: Size.infinite,
        painter: _Stage3DPainter(
          quads: quads,
          yaw: _yaw,
          pitch: _pitch,
          distance: widget.distance,
          wallColor: widget.wallColor,
          floorColor: widget.floorColor,
          labels: widget.labels,
        ),
      ),
    );
  }
}

class _Stage3DPainter extends CustomPainter {
  final List<Quad3D> quads;
  final double yaw;
  final double pitch;
  final double distance;
  final Color wallColor;
  final Color floorColor;
  final List<Text3D> labels;

  _Stage3DPainter({
    required this.quads,
    required this.yaw,
    required this.pitch,
    required this.distance,
    required this.wallColor,
    required this.floorColor,
    required this.labels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    Offset? project(double x, double y, double z) {
      // Rotate around Y then X, then perspective-project.
      final rx = x * cosY - z * sinY;
      final rz = x * sinY + z * cosY;
      final ry = y * cosP - rz * sinP;
      final rz2 = y * sinP + rz * cosP + distance;
      if (rz2 <= 1) return null;
      final focus = size.width * 0.9;
      return Offset(center.dx + rx * focus / rz2, center.dy - ry * focus / rz2);
    }

    // Collect painted quads with their depth for a back-to-front sort.
    final painted = <({List<Offset> points, double depth, String surface})>[];
    for (final quad in quads) {
      final pts = <Offset>[];
      var depth = 0.0;
      var ok = true;
      for (final v in quad.points) {
        final p = project(v.x, v.y, v.z);
        if (p == null) {
          ok = false;
          break;
        }
        pts.add(p);
        depth += v.z;
      }
      if (!ok || pts.length < 3) continue;
      painted.add((
        points: pts,
        depth: depth / quad.points.length,
        surface: quad.surface
      ));
    }
    painted.sort((a, b) => b.depth.compareTo(a.depth));

    for (final q in painted) {
      final base = _surfaceColor(q.surface);
      final shade =
          (0.75 + 0.25 * ((q.depth.abs() % 1000) / 1000)).clamp(0.5, 1.0);
      final paint = Paint()..color = Color.lerp(Colors.black, base, shade)!;
      final path = Path()..moveTo(q.points.first.dx, q.points.first.dy);
      for (final p in q.points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }

    // Draw the labels last, front to back, so a label always reads over the
    // geometry it belongs to.
    final ordered = List<Text3D>.of(labels)
      ..sort((a, b) {
        final da = a.anchor3d().z;
        final db = b.anchor3d().z;
        return da.compareTo(db);
      });
    for (final label in ordered) {
      final a = label.anchor3d();
      final p = project(a.x, a.z, a.y);
      if (p == null) continue;
      final painter = TextPainter(
        text: TextSpan(
          text: label.text,
          style: label.style().copyWith(
                fontSize:
                    (label.options.fontSize * 12 / math.max(a.y + distance, 1))
                        .clamp(8.0, 40.0),
              ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final alignment = label.alignment();
      final dx = p.dx - painter.width * (0.5 + alignment.x * 0.5);
      final dy = p.dy - painter.height * (0.5 + alignment.y * 0.5);
      painter.paint(canvas, Offset(dx, dy));
    }
  }

  /// The colour for a surface tag: the floor, a wall, or an item slot.
  Color _surfaceColor(String surface) {
    if (surface == 'floor') return floorColor;
    if (surface == 'ceiling') return Color.lerp(wallColor, Colors.white, 0.5)!;
    if (surface == 'wall') return wallColor;
    const itemColors = <String, Color>{
      'item:frame': Color(0xFFB0413E),
      'item:door': Color(0xFFD9C7A4),
      'item:leftDoor': Color(0xFFD9C7A4),
      'item:rightDoor': Color(0xFFD9C7A4),
      'item:doorHandle': Color(0xFFF0F0FF),
      'item:glass': Color(0xFF87CEEB),
      'item:onFloor': Color(0xFF6D7B8D),
      'item:onWall': Color(0xFF8E7CC3),
      'item:inWall': Color(0xFF8E7CC3),
      'item:inWallFloor': Color(0xFF8E7CC3),
      'item:wallFloor': Color(0xFF8E7CC3),
      'item:roof': Color(0xFF5F6B7A),
      'item:free': Color(0xFFB8B8B8),
    };
    return itemColors[surface] ?? const Color(0xFF7A869A);
  }

  @override
  bool shouldRepaint(covariant _Stage3DPainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.distance != distance ||
      oldDelegate.quads != quads ||
      oldDelegate.labels != labels;
}
