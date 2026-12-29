// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// The floorplan plan model and the geometry builder: a plan validates, round
// trips through JSON, and extrudes into floor, ceiling and wall quads.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real8_floorplan_ui/real8_floorplan_ui.dart';

Plan _square() => const Plan(
      name: 'Living room',
      corners: <PlanPoint>[
        PlanPoint(0, 0),
        PlanPoint(400, 0),
        PlanPoint(400, 300),
        PlanPoint(0, 300),
      ],
      walls: <PlanWall>[
        PlanWall(from: 0, to: 1, height: 250),
        PlanWall(from: 1, to: 2, height: 250),
        PlanWall(from: 2, to: 3, height: 250),
        PlanWall(from: 3, to: 0, height: 250),
      ],
      rooms: <PlanRoom>[
        PlanRoom(name: 'Living', corners: <int>[0, 1, 2, 3]),
      ],
    );

void main() {
  test('a valid plan validates clean', () {
    expect(_square().validate(), isEmpty);
  });

  test('a wall referencing a missing corner is refused', () {
    final bad = Plan(
      corners: const <PlanPoint>[PlanPoint(0, 0)],
      walls: const <PlanWall>[PlanWall(from: 0, to: 1)],
    );
    expect(bad.validate().join('\n'), contains('missing corner'));
  });

  test('a room without three corners is refused', () {
    final bad = Plan(
      corners: const <PlanPoint>[PlanPoint(0, 0), PlanPoint(1, 0)],
      rooms: const <PlanRoom>[
        PlanRoom(name: 'Bad', corners: <int>[0, 1])
      ],
    );
    expect(bad.validate().join('\n'), contains('at least three corners'));
  });

  test('a plan round-trips through JSON', () {
    final plan = _square();
    final restored = Plan.fromJson(plan.toJson());
    expect(restored, isNotNull);
    expect(restored!.corners.length, 4);
    expect(restored.rooms.single.name, 'Living');
    expect(restored.toJson(), plan.toJson());
  });

  test('the geometry builder emits floor, ceiling and wall quads', () {
    final quads = FloorGeometry.build(_square());
    expect(quads.where((q) => q.surface == 'floor').length, 1);
    expect(quads.where((q) => q.surface == 'ceiling').length, 1);
    expect(quads.where((q) => q.surface == 'wall').length, 4);
  });

  test('a wall quad spans floor to wall height', () {
    final quads = FloorGeometry.walls(_square());
    final ys = quads.first.points.map((p) => p.y).toList()..sort();
    expect(ys.first, 0);
    expect(ys.last, 250);
  });

  testWidgets('the 2D editor adds a corner on a tap', (tester) async {
    Plan? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 400,
            child: Floorplan2DEditor(
              plan: const Plan(),
              onPlanChanged: (p) => captured = p,
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(200, 200));
    expect(captured, isNotNull);
    expect(captured!.corners.length, 1);
  });

  testWidgets('the 3D stage paints the plan without error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 400,
            child: Floorplan3DStage(plan: _square()),
          ),
        ),
      ),
    );
    expect(find.byType(Floorplan3DStage), findsOneWidget);
  });
}
