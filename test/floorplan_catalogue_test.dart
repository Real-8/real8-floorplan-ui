// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// Tests for the parametric door catalogue, the item catalogue and the 3D text
// labels: the geometry and the resolved styles are pure functions.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real8_floorplan_ui/real8_floorplan_ui.dart';

void main() {
  group('ParametricDoor', () {
    test('clamps the frame size and the ratio', () {
      const door = DoorParameters(frameSize: 100, doorRatio: 4);
      final clamped = door.validated();
      expect(clamped.frameSize, 25);
      expect(clamped.doorRatio, 1.0);
      const small = DoorParameters(frameSize: 1, doorRatio: -2);
      expect(small.validated().frameSize, 5);
      expect(small.validated().doorRatio, 0.0);
    });

    test('builds a frame, a leaf and a handle by default', () {
      const door = ParametricDoor();
      final quads = door.build();
      expect(quads, isNotEmpty);
      expect(
        quads.where((q) => q.material == DoorMaterial.frame),
        isNotEmpty,
      );
      expect(
        quads.where((q) => q.material == DoorMaterial.rightDoor),
        isNotEmpty,
      );
      expect(
        quads.where((q) => q.material == DoorMaterial.doorHandle),
        isNotEmpty,
      );
    });

    test('no doors leaves the frame and skips the leaf', () {
      const door = ParametricDoor(
        parameters: DoorParameters(openDirection: DoorOpenDirection.noDoors),
      );
      expect(door.leafQuads(), isEmpty);
      expect(door.handleQuads(), isEmpty);
      expect(door.frameQuads(), isNotEmpty);
    });

    test('both sides emits two leaves and a left side emits one', () {
      const both = ParametricDoor(
        parameters: DoorParameters(openDirection: DoorOpenDirection.bothSides),
      );
      final materials = both.leafQuads().map((q) => q.material).toSet();
      expect(materials, contains(DoorMaterial.leftDoor));
      expect(materials, contains(DoorMaterial.rightDoor));

      const left = ParametricDoor(
        parameters: DoorParameters(openDirection: DoorOpenDirection.left),
      );
      final leftMaterials = left.leafQuads().map((q) => q.material).toSet();
      expect(leftMaterials, contains(DoorMaterial.leftDoor));
      expect(leftMaterials, isNot(contains(DoorMaterial.rightDoor)));
    });

    test('a glazed model emits glass and a solid model does not', () {
      expect(
          const ParametricDoor(model: DoorModel.model1).glassQuads(), isEmpty);
      expect(
        const ParametricDoor(model: DoorModel.model5).glassQuads(),
        isNotEmpty,
      );
    });

    test('a handle type of none emits no handle', () {
      const door = ParametricDoor(
        parameters: DoorParameters(handleType: DoorHandleType.none),
      );
      expect(door.handleQuads(), isEmpty);
    });

    test('round-trips through JSON', () {
      const door = ParametricDoor(
        model: DoorModel.model3,
        parameters: DoorParameters(
          frameWidth: 120,
          openDirection: DoorOpenDirection.left,
          handleType: DoorHandleType.handle02,
        ),
      );
      final decoded = ParametricDoor.fromJson(door.toJson());
      expect(decoded.model, DoorModel.model3);
      expect(decoded.parameters.frameWidth, 120);
      expect(decoded.parameters.openDirection, DoorOpenDirection.left);
      expect(decoded.parameters.handleType, DoorHandleType.handle02);
    });

    test('parses a colour and falls back to grey', () {
      expect(RgbColor.parse('#FF0000'), const RgbColor(255, 0, 0));
      expect(RgbColor.parse('nonsense'), const RgbColor(128, 128, 128));
      expect(const RgbColor(0, 255, 128).toHex(), '#00ff80');
    });
  });

  group('ItemCatalogue', () {
    test('declares six doors and the furniture the detectors report', () {
      expect(ItemCatalogue.doors.length, DoorModel.values.length);
      expect(ItemCatalogue.detectableCodes, contains('door_model1'));
      expect(ItemCatalogue.detectableCodes, contains('window1'));
      expect(ItemCatalogue.detectableCodes, contains('sofa1'));
    });

    test('every detectable code resolves to a definition', () {
      for (final code in ItemCatalogue.detectableCodes) {
        expect(
          ItemCatalogue.byCode(code),
          isNotNull,
          reason: 'code $code has no catalogue definition',
        );
      }
    });

    test('wall-bound items declare the wall need', () {
      expect(ItemCatalogue.window.needsWall, isTrue);
      expect(ItemCatalogue.doors.first.cutsWall, isTrue);
      final sofa = ItemCatalogue.byCode('sofa1')!;
      expect(sofa.needsWall, isFalse);
      expect(sofa.rotatesFreely, isTrue);
    });

    test('a door item resolves to a parametric door', () {
      final door = ItemCatalogue.doors.first.door();
      expect(door, isNotNull);
      expect(door!.model, DoorModel.model1);
    });

    test('a fixed item has no parametric door', () {
      expect(ItemCatalogue.byCode('sofa1')!.door(), isNull);
    });

    test('round-trips through JSON', () {
      const definition = ItemDefinition(
        code: 'desk',
        label: 'Desk',
        attachment: ItemAttachment.wallFloor,
        width: 140,
        depth: 70,
        height: 75,
      );
      final decoded = ItemDefinition.fromJson(definition.toJson());
      expect(decoded, isNotNull);
      expect(decoded!.code, 'desk');
      expect(decoded.attachment, ItemAttachment.wallFloor);
      expect(decoded.width, 140);
    });

    test('places a catalogue row as a plan item', () {
      final item = ItemCatalogue.place(
        ItemCatalogue.window,
        room: 'living',
        position: const PlanPoint(100, 50),
      );
      expect(item.kind, 'window1');
      expect(item.room, 'living');
      expect(item.width, 120);
      expect(item.elevation, 90);
    });
  });

  group('Text3D', () {
    test('resolves the alignment for every anchor', () {
      expect(
        const Text3D(text: 'A', position: PlanPoint(0, 0)).alignment(),
        Alignment.center,
      );
      expect(
        const Text3D(
          text: 'A',
          position: PlanPoint(0, 0),
          options: Text3DOptions(align: Text3DAlign.bottomRight),
        ).alignment(),
        Alignment.bottomRight,
      );
    });

    test('parses the font shorthand', () {
      final parsed = Text3DOptions.fromFontShorthand('30px Arial');
      expect(parsed.fontSize, 30);
      expect(parsed.fontFamily, 'Arial');
      expect(parsed.fontShorthand, '30px Arial');
    });

    test('resolves a fill colour and a shadow', () {
      const label = Text3D(
        text: 'Room',
        position: PlanPoint(0, 0),
        options: Text3DOptions(
          fillStyle: '#FF0000',
          shadowColor: 'rgba(0, 0, 0, 128)',
          shadowBlur: 4,
        ),
      );
      final style = label.style();
      expect(style.color, const Color(0xFFFF0000));
      expect(style.shadows, isNotEmpty);
      expect(style.shadows!.first.blurRadius, 4);
    });

    test('a zero blur emits no shadow', () {
      const label = Text3D(text: 'Room', position: PlanPoint(0, 0));
      expect(label.style().shadows, isEmpty);
    });

    test('the footprint is centred on the anchor', () {
      const label = Text3D(
        text: 'Room',
        position: PlanPoint(100, 100),
        width: 60,
        height: 20,
      );
      final corners = label.footprint();
      expect(corners.length, 4);
      final centreX = corners.fold<double>(0, (s, p) => s + p.x) / 4;
      final centreY = corners.fold<double>(0, (s, p) => s + p.y) / 4;
      expect(centreX, 100);
      expect(centreY, 100);
    });

    test('a room label sits at the centroid of its corners', () {
      final label = RoomLabel.forRoom(
        name: 'Kitchen',
        corners: const <PlanPoint>[
          PlanPoint(0, 0),
          PlanPoint(400, 0),
          PlanPoint(400, 300),
          PlanPoint(0, 300),
        ],
      );
      expect(label.position.x, 200);
      expect(label.position.y, 150);
      expect(label.text, 'Kitchen');
    });

    test('round-trips through JSON', () {
      const label = Text3D(
        text: 'Living',
        position: PlanPoint(10, 20),
        elevation: 150,
        options: Text3DOptions(
          fontSize: 24,
          fillStyle: '#102030',
          align: Text3DAlign.topLeft,
        ),
      );
      final decoded = Text3D.fromJson(label.toJson());
      expect(decoded, isNotNull);
      expect(decoded!.text, 'Living');
      expect(decoded.position.x, 10);
      expect(decoded.options.align, Text3DAlign.topLeft);
      expect(decoded.elevation, 150);
    });
  });
}
