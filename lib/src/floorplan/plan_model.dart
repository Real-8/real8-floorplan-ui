// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// The floorplan plan model: corners, walls, rooms and room items, and the
// geometry builder that extrudes them for the 3D stage.
//
// The model is unit-tested without a GPU: the geometry builder is a pure
// function of the plan, so a room's walls and floor can be asserted in a test.
// The Angular source carried the same model (corners, walls, rooms, half
// edges) inside three.js; here the model is Flutter-native and the stage
// renders the emitted quads.

import 'dart:math' as math;

import 'item_catalogue.dart';

/// A point on the plan in centimetres.
class PlanPoint {
  /// X coordinate in centimetres.
  final double x;

  /// Y coordinate in centimetres (plan space, before extrusion).
  final double y;

  const PlanPoint(this.x, this.y);

  /// A point translated by ([dx], [dy]).
  PlanPoint translate(double dx, double dy) => PlanPoint(x + dx, y + dy);

  /// The distance to another point.
  double distanceTo(PlanPoint other) =>
      math.sqrt(math.pow(x - other.x, 2) + math.pow(y - other.y, 2));

  /// Whether the point is within [tolerance] of another point.
  bool near(PlanPoint other, {double tolerance = 0.5}) =>
      distanceTo(other) <= tolerance;

  Map<String, dynamic> toJson() => <String, dynamic>{'x': x, 'y': y};

  static PlanPoint fromJson(Object? value) {
    if (value is! Map) return const PlanPoint(0, 0);
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    return PlanPoint(
      (map['x'] as num?)?.toDouble() ?? 0,
      (map['y'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlanPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'PlanPoint($x, $y)';
}

/// A wall segment between two corners.
class PlanWall {
  /// The start corner index.
  final int from;

  /// The end corner index.
  final int to;

  /// The wall height in centimetres.
  final double height;

  const PlanWall({
    required this.from,
    required this.to,
    this.height = 250,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'from': from,
        'to': to,
        'height': height,
      };

  static PlanWall? fromJson(Object? value) {
    if (value is! Map) return null;
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    final from = map['from'];
    final to = map['to'];
    if (from is! int || to is! int) return null;
    return PlanWall(
      from: from,
      to: to,
      height: (map['height'] as num?)?.toDouble() ?? 250,
    );
  }
}

/// A room: a closed polygon of corner indices with a floor and ceiling level.
class PlanRoom {
  /// The room name.
  final String name;

  /// The corner indices in polygon order.
  final List<int> corners;

  /// The floor elevation in centimetres.
  final double floor;

  /// The ceiling elevation in centimetres.
  final double ceiling;

  const PlanRoom({
    required this.name,
    required this.corners,
    this.floor = 0,
    this.ceiling = 250,
  });

  /// The wall height of the room.
  double get height => ceiling - floor;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'corners': corners,
        'floor': floor,
        'ceiling': ceiling,
      };

  static PlanRoom? fromJson(Object? value) {
    if (value is! Map) return null;
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    final name = map['name'];
    final raw = map['corners'];
    if (name is! String || raw is! List) return null;
    final corners = raw.whereType<num>().map((n) => n.toInt()).toList();
    if (corners.length < 3) return null;
    return PlanRoom(
      name: name,
      corners: corners,
      floor: (map['floor'] as num?)?.toDouble() ?? 0,
      ceiling: (map['ceiling'] as num?)?.toDouble() ?? 250,
    );
  }
}

/// One item placed inside a room (furniture, a door, a window).
class PlanItem {
  /// The item kind (e.g. `door`, `window`, `sofa`).
  final String kind;

  /// The room the item belongs to.
  final String room;

  /// The item position in plan space.
  final PlanPoint position;

  /// The item rotation in degrees.
  final double rotation;

  /// The item footprint in centimetres.
  final double width;
  final double depth;

  /// The item elevation above the room floor.
  final double elevation;

  const PlanItem({
    required this.kind,
    required this.room,
    required this.position,
    this.rotation = 0,
    this.width = 80,
    this.depth = 40,
    this.elevation = 0,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'kind': kind,
        'room': room,
        'position': position.toJson(),
        'rotation': rotation,
        'width': width,
        'depth': depth,
        'elevation': elevation,
      };

  static PlanItem? fromJson(Object? value) {
    if (value is! Map) return null;
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    final kind = map['kind'];
    final room = map['room'];
    if (kind is! String || room is! String) return null;
    return PlanItem(
      kind: kind,
      room: room,
      position: PlanPoint.fromJson(map['position']),
      rotation: (map['rotation'] as num?)?.toDouble() ?? 0,
      width: (map['width'] as num?)?.toDouble() ?? 80,
      depth: (map['depth'] as num?)?.toDouble() ?? 40,
      elevation: (map['elevation'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// A floorplan: corners, walls, rooms and items.
class Plan {
  /// The corner points.
  final List<PlanPoint> corners;

  /// The wall segments.
  final List<PlanWall> walls;

  /// The rooms.
  final List<PlanRoom> rooms;

  /// The items.
  final List<PlanItem> items;

  /// The design name.
  final String name;

  const Plan({
    this.corners = const <PlanPoint>[],
    this.walls = const <PlanWall>[],
    this.rooms = const <PlanRoom>[],
    this.items = const <PlanItem>[],
    this.name = 'Untitled',
  });

  /// Validate the plan: every wall and room corner must exist, a wall must
  /// have two distinct ends, and a room polygon must have at least three
  /// corners.
  List<String> validate() {
    final errors = <String>[];
    for (final wall in walls) {
      if (wall.from < 0 || wall.from >= corners.length) {
        errors.add('wall references missing corner ${wall.from}');
      }
      if (wall.to < 0 || wall.to >= corners.length) {
        errors.add('wall references missing corner ${wall.to}');
      }
      if (wall.from == wall.to) {
        errors.add('wall ${wall.from} has the same corner at both ends');
      }
      if (wall.height <= 0)
        errors.add('wall ${wall.from}-${wall.to} height must be positive');
    }
    for (final room in rooms) {
      if (room.corners.length < 3) {
        errors.add('room "${room.name}" needs at least three corners');
      }
      for (final corner in room.corners) {
        if (corner < 0 || corner >= corners.length) {
          errors.add('room "${room.name}" references missing corner $corner');
        }
      }
      if (room.ceiling <= room.floor) {
        errors.add('room "${room.name}" ceiling must be above its floor');
      }
    }
    for (final item in items) {
      if (!rooms.any((r) => r.name == item.room)) {
        errors.add('item ${item.kind} references missing room "${item.room}"');
      }
    }
    return errors;
  }

  /// Encode the plan for persistence or the service.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'corners': corners.map((c) => c.toJson()).toList(),
        'walls': walls.map((w) => w.toJson()).toList(),
        'rooms': rooms.map((r) => r.toJson()).toList(),
        'items': items.map((i) => i.toJson()).toList(),
      };

  /// Decode a plan, or null when the document is not a plan.
  static Plan? fromJson(Object? value) {
    if (value is! Map) return null;
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    final corners = <PlanPoint>[];
    for (final raw in (map['corners'] as List? ?? const [])) {
      corners.add(PlanPoint.fromJson(raw));
    }
    final walls = <PlanWall>[];
    for (final raw in (map['walls'] as List? ?? const [])) {
      final wall = PlanWall.fromJson(raw);
      if (wall != null) walls.add(wall);
    }
    final rooms = <PlanRoom>[];
    for (final raw in (map['rooms'] as List? ?? const [])) {
      final room = PlanRoom.fromJson(raw);
      if (room != null) rooms.add(room);
    }
    final items = <PlanItem>[];
    for (final raw in (map['items'] as List? ?? const [])) {
      final item = PlanItem.fromJson(raw);
      if (item != null) items.add(item);
    }
    return Plan(
      name: map['name'] as String? ?? 'Untitled',
      corners: corners,
      walls: walls,
      rooms: rooms,
      items: items,
    );
  }
}

/// One emitted quad of extruded geometry: four corners in 3D centimetres.
class Quad3D {
  /// The four corners in order around the quad.
  final List<Vec3> points;

  /// The surface kind (`floor`, `ceiling`, `wall`).
  final String surface;

  const Quad3D(this.points, this.surface);
}

/// A 3D point in centimetres.
class Vec3 {
  /// X coordinate.
  final double x;

  /// Y coordinate (vertical).
  final double y;

  /// Z coordinate.
  final double z;

  const Vec3(this.x, this.y, this.z);
}

/// The extrude stage: turns a [Plan] into quads the 3D stage draws.
class FloorGeometry {
  FloorGeometry._();

  /// Build the floor polygon quads for [room] from [corners].
  static List<Quad3D> roomFloor(PlanRoom room, List<PlanPoint> corners) {
    final points = <Vec3>[];
    for (final index in room.corners) {
      if (index < 0 || index >= corners.length) continue;
      final corner = corners[index];
      points.add(Vec3(corner.x, room.floor, corner.y));
    }
    if (points.length < 3) return const <Quad3D>[];
    return <Quad3D>[Quad3D(_asQuad(points), 'floor')];
  }

  /// Build the ceiling polygon quads for [room] from [corners].
  static List<Quad3D> roomCeiling(PlanRoom room, List<PlanPoint> corners) {
    final points = <Vec3>[];
    for (final index in room.corners) {
      if (index < 0 || index >= corners.length) continue;
      final corner = corners[index];
      points.add(Vec3(corner.x, room.ceiling, corner.y));
    }
    if (points.length < 3) return const <Quad3D>[];
    return <Quad3D>[Quad3D(_asQuad(points), 'ceiling')];
  }

  /// Build the wall quads for a plan: each wall becomes a vertical quad
  /// between its two corners at the wall height.
  static List<Quad3D> walls(Plan plan) {
    final out = <Quad3D>[];
    for (final wall in plan.walls) {
      if (wall.from < 0 ||
          wall.from >= plan.corners.length ||
          wall.to < 0 ||
          wall.to >= plan.corners.length) {
        continue;
      }
      final a = plan.corners[wall.from];
      final b = plan.corners[wall.to];
      out.add(Quad3D(
        <Vec3>[
          Vec3(a.x, 0, a.y),
          Vec3(b.x, 0, b.y),
          Vec3(b.x, wall.height, b.y),
          Vec3(a.x, wall.height, a.y),
        ],
        'wall',
      ));
    }
    return out;
  }

  /// Build the item quads for a plan: a door item emits its parametric frame,
  /// leaf, handle and glass; every other catalogue item emits its bounding box
  /// at its elevation.
  static List<Quad3D> items(Plan plan) {
    final out = <Quad3D>[];
    for (final item in plan.items) {
      final definition = ItemCatalogue.byCode(item.kind);
      if (definition == null) continue;
      if (definition.parametric) {
        final door = definition.door();
        if (door != null) {
          for (final quad in door.build()) {
            out.add(Quad3D(
              _rotateQuad(quad.points, item),
              'item:${quad.material.name}',
            ));
          }
          continue;
        }
      }
      final halfWidth = item.width * 0.5;
      final halfDepth = item.depth * 0.5;
      final base = item.elevation;
      final top = item.elevation + definition.height;
      final box = <Vec3>[
        Vec3(-halfWidth, base, -halfDepth),
        Vec3(halfWidth, base, -halfDepth),
        Vec3(halfWidth, base, halfDepth),
        Vec3(-halfWidth, base, halfDepth),
        Vec3(-halfWidth, top, -halfDepth),
        Vec3(halfWidth, top, -halfDepth),
        Vec3(halfWidth, top, halfDepth),
        Vec3(-halfWidth, top, halfDepth),
      ].map((v) => _place(v, item)).toList();
      const faces = <List<int>>[
        <int>[0, 1, 2, 3],
        <int>[4, 5, 6, 7],
        <int>[0, 1, 5, 4],
        <int>[1, 2, 6, 5],
        <int>[2, 3, 7, 6],
        <int>[3, 0, 4, 7],
      ];
      for (final face in faces) {
        out.add(Quad3D(
          <Vec3>[box[face[0]], box[face[1]], box[face[2]], box[face[3]]],
          'item:${definition.attachment.name}',
        ));
      }
    }
    return out;
  }

  /// Build every quad of a plan.
  static List<Quad3D> build(Plan plan) {
    final out = <Quad3D>[];
    for (final room in plan.rooms) {
      out.addAll(roomFloor(room, plan.corners));
      out.addAll(roomCeiling(room, plan.corners));
    }
    out.addAll(walls(plan));
    out.addAll(items(plan));
    return out;
  }

  /// Place a point from an item's local space into plan space.
  static Vec3 _place(Vec3 local, PlanItem item) =>
      _rotate(local, item.rotation, item.position);

  /// Rotate an item-space quad into plan space.
  static List<Vec3> _rotateQuad(List<Vec3> points, PlanItem item) =>
      points.map((v) => _place(v, item)).toList();

  static Vec3 _rotate(Vec3 local, double degrees, PlanPoint origin) {
    final radians = degrees * math.pi / 180;
    final cos = math.cos(radians);
    final sin = math.sin(radians);
    // Rotate about the vertical axis, then translate into place.
    final x = local.x * cos - local.z * sin;
    final z = local.x * sin + local.z * cos;
    return Vec3(origin.x + x, local.y, origin.y + z);
  }

  static List<Vec3> _asQuad(List<Vec3> polygon) {
    if (polygon.length <= 4) return polygon;
    return <Vec3>[polygon[0], polygon[1], polygon[2], polygon[3]];
  }
}
