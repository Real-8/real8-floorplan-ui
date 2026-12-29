// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// The parametric door catalogue: six door models, their open directions and
// handle types, and the geometry each one emits for the 3D stage.
//
// The Angular source carried the same catalogue inside three.js
// (ParametricBaseDoor plus five subclasses, a DoorFactory and door handle
// generators). Here the model is a pure value type and the geometry is a
// list of quads so a test can assert a frame, a leaf and a handle without a
// GPU.

import 'plan_model.dart';

/// Which way a door leaf opens within its frame.
enum DoorOpenDirection {
  /// The leaf opens to the right of the frame.
  right,

  /// The leaf opens to the left of the frame.
  left,

  /// Two leaves open to both sides.
  bothSides,

  /// A frame with no leaf (an opening).
  noDoors,
}

/// The handle style a door carries.
enum DoorHandleType {
  /// No handle.
  none,

  /// Lever handle.
  handle01,

  /// Bar handle.
  handle02,

  /// Knob handle.
  handle03,

  /// Pull handle.
  handle04,
}

/// A parsed RGB colour.
class RgbColor {
  /// Red channel 0..255.
  final int red;

  /// Green channel 0..255.
  final int green;

  /// Blue channel 0..255.
  final int blue;

  const RgbColor(this.red, this.green, this.blue);

  /// Parse `#RRGGBB` or `RRGGBB`; an unreadable value yields mid grey.
  static RgbColor parse(String? text) {
    final cleaned = (text ?? '').replaceAll('#', '').trim();
    if (cleaned.length != 6) return const RgbColor(128, 128, 128);
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return const RgbColor(128, 128, 128);
    return RgbColor((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF);
  }

  /// The `#RRGGBB` form.
  String toHex() => '#${red.toRadixString(16).padLeft(2, '0')}'
      '${green.toRadixString(16).padLeft(2, '0')}'
      '${blue.toRadixString(16).padLeft(2, '0')}';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'red': red,
        'green': green,
        'blue': blue,
      };

  static RgbColor fromJson(Object? value) {
    if (value is! Map) return const RgbColor(128, 128, 128);
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    return RgbColor(
      (map['red'] as num?)?.toInt() ?? 128,
      (map['green'] as num?)?.toInt() ?? 128,
      (map['blue'] as num?)?.toInt() ?? 128,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RgbColor &&
      other.red == red &&
      other.green == green &&
      other.blue == blue;

  @override
  int get hashCode => Object.hash(red, green, blue);
}

/// The door parameters the stage and the operator form share.
class DoorParameters {
  /// Frame profile size in centimetres, clamped to 5..25.
  final double frameSize;

  /// Frame width in centimetres.
  final double frameWidth;

  /// Frame height in centimetres.
  final double frameHeight;

  /// Frame thickness in centimetres.
  final double frameThickness;

  /// Width ratio of the left leaf, clamped to 0..1.
  final double doorRatio;

  /// Which way the leaf opens.
  final DoorOpenDirection openDirection;

  /// The handle style.
  final DoorHandleType handleType;

  /// Frame colour.
  final RgbColor frameColor;

  /// Leaf colour.
  final RgbColor doorColor;

  /// Handle colour.
  final RgbColor doorHandleColor;

  /// Glass colour.
  final RgbColor glassColor;

  const DoorParameters({
    this.frameSize = 5,
    this.frameWidth = 100,
    this.frameHeight = 200,
    this.frameThickness = 20,
    this.doorRatio = 0.5,
    this.openDirection = DoorOpenDirection.right,
    this.handleType = DoorHandleType.handle01,
    this.frameColor = const RgbColor(255, 0, 0),
    this.doorColor = const RgbColor(224, 224, 238),
    this.doorHandleColor = const RgbColor(240, 240, 240),
    this.glassColor = const RgbColor(135, 206, 235),
  });

  /// A copy with the requested values clamped to the legal ranges.
  DoorParameters validated() => DoorParameters(
        frameSize: frameSize.clamp(5.0, 25.0),
        frameWidth: frameWidth > 0 ? frameWidth : 100,
        frameHeight: frameHeight > 0 ? frameHeight : 200,
        frameThickness: frameThickness > 0 ? frameThickness : 20,
        doorRatio: doorRatio.clamp(0.0, 1.0),
        openDirection: openDirection,
        handleType: handleType,
        frameColor: frameColor,
        doorColor: doorColor,
        doorHandleColor: doorHandleColor,
        glassColor: glassColor,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'frameSize': frameSize,
        'frameWidth': frameWidth,
        'frameHeight': frameHeight,
        'frameThickness': frameThickness,
        'doorRatio': doorRatio,
        'openDirection': openDirection.name,
        'handleType': handleType.name,
        'frameColor': frameColor.toJson(),
        'doorColor': doorColor.toJson(),
        'doorHandleColor': doorHandleColor.toJson(),
        'glassColor': glassColor.toJson(),
      };

  static DoorParameters fromJson(Object? value) {
    if (value is! Map) return const DoorParameters();
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    return DoorParameters(
      frameSize: (map['frameSize'] as num?)?.toDouble() ?? 5,
      frameWidth: (map['frameWidth'] as num?)?.toDouble() ?? 100,
      frameHeight: (map['frameHeight'] as num?)?.toDouble() ?? 200,
      frameThickness: (map['frameThickness'] as num?)?.toDouble() ?? 20,
      doorRatio: (map['doorRatio'] as num?)?.toDouble() ?? 0.5,
      openDirection: _directionFromName(map['openDirection']),
      handleType: _handleFromName(map['handleType']),
      frameColor: RgbColor.fromJson(map['frameColor']),
      doorColor: RgbColor.fromJson(map['doorColor']),
      doorHandleColor: RgbColor.fromJson(map['doorHandleColor']),
      glassColor: RgbColor.fromJson(map['glassColor']),
    ).validated();
  }
}

DoorOpenDirection _directionFromName(Object? value) {
  for (final direction in DoorOpenDirection.values) {
    if (direction.name == value) return direction;
  }
  return DoorOpenDirection.right;
}

DoorHandleType _handleFromName(Object? value) {
  for (final handle in DoorHandleType.values) {
    if (handle.name == value) return handle;
  }
  return DoorHandleType.handle01;
}

/// The six parametric door models the catalogue ships.
enum DoorModel {
  /// Model 1: the base single leaf.
  model1,

  /// Model 2.
  model2,

  /// Model 3.
  model3,

  /// Model 4.
  model4,

  /// Model 5.
  model5,

  /// Model 6.
  model6,
}

/// One emitted door face, tagged with the material slot the renderer uses.
class DoorQuad {
  /// The four corners in centimetres.
  final List<Vec3> points;

  /// Which material the face uses.
  final DoorMaterial material;

  const DoorQuad(this.points, this.material);

  /// The face centre.
  Vec3 get centre => Vec3(
        points.fold<double>(0, (sum, p) => sum + p.x) / points.length,
        points.fold<double>(0, (sum, p) => sum + p.y) / points.length,
        points.fold<double>(0, (sum, p) => sum + p.z) / points.length,
      );
}

/// The material slots a door geometry carries (matches the six slots of the
/// Angular source).
enum DoorMaterial {
  /// The frame.
  frame,

  /// The door leaf.
  door,

  /// The left leaf.
  leftDoor,

  /// The right leaf.
  rightDoor,

  /// The handle.
  doorHandle,

  /// The glass.
  glass,
}

/// A parametric door: a model plus its parameters.
class ParametricDoor {
  /// Which model.
  final DoorModel model;

  /// The validated parameters.
  final DoorParameters parameters;

  const ParametricDoor({
    this.model = DoorModel.model1,
    this.parameters = const DoorParameters(),
  });

  /// The door frame geometry.
  ///
  /// The frame is the opening the leaf sits in, built from the four profile
  /// slabs (two jambs and the head). The original emitted one welded mesh;
  /// here each slab is a quad set so the stage and a test agree.
  List<DoorQuad> frameQuads() {
    final p = parameters.validated();
    final wf = p.frameWidth * 0.5 - p.frameSize;
    final hf = p.frameHeight - p.frameSize;
    final halfDepth = p.frameThickness * 0.5;
    final sf = p.frameSize;
    final quads = <DoorQuad>[];
    void slab(
      double x0,
      double x1,
      double y0,
      double y1,
      double z0,
      double z1,
    ) {
      quads.addAll(_boxQuads(
        Vec3(x0, y0, z0),
        Vec3(x1, y1, z1),
        DoorMaterial.frame,
      ));
    }

    // Left jamb, right jamb and the head.
    slab(-wf - sf, -wf, -halfDepth, halfDepth, 0, hf + sf);
    slab(wf, wf + sf, -halfDepth, halfDepth, 0, hf + sf);
    slab(-wf, wf, -halfDepth, halfDepth, hf, hf + sf);
    return quads;
  }

  /// The leaf geometry for the requested direction and ratio.
  ///
  /// A leaf is a slab from the floor to the head inside the frame opening.
  List<DoorQuad> leafQuads() {
    final p = parameters.validated();
    final sf = p.frameSize;
    final leafWidth = p.frameWidth - sf * 2 - 0.5;
    final leafHeight = p.frameHeight - sf * 2 - 0.5;
    final halfDepth = p.frameThickness * 0.25;
    final quads = <DoorQuad>[];

    void leaf(double x0, double x1, double z0, double z1, DoorMaterial slot) {
      quads.addAll(_boxQuads(
        Vec3(x0, -halfDepth, z0),
        Vec3(x1, halfDepth, z1),
        slot,
      ));
    }

    switch (p.openDirection) {
      case DoorOpenDirection.noDoors:
        break;
      case DoorOpenDirection.left:
        leaf(-leafWidth, 0, 0, leafHeight, DoorMaterial.leftDoor);
      case DoorOpenDirection.right:
        leaf(0, leafWidth, 0, leafHeight, DoorMaterial.rightDoor);
      case DoorOpenDirection.bothSides:
        final left = leafWidth * p.doorRatio;
        leaf(-leafWidth, -leafWidth + left, 0, leafHeight,
            DoorMaterial.leftDoor);
        leaf(-leafWidth + left, 0, 0, leafHeight, DoorMaterial.rightDoor);
    }
    return quads;
  }

  /// The handle geometry for the configured handle type, or an empty list for
  /// [DoorHandleType.none].
  List<DoorQuad> handleQuads() {
    final p = parameters.validated();
    if (p.handleType == DoorHandleType.none ||
        p.openDirection == DoorOpenDirection.noDoors) {
      return const <DoorQuad>[];
    }
    final sf = p.frameSize;
    final leafHeight = p.frameHeight - sf * 2 - 0.5;
    final handleHeight = leafHeight * 0.45;
    final offset = p.frameWidth * 0.25;
    final thickness = p.handleType == DoorHandleType.handle02 ? 3.0 : 2.0;
    final reach = p.handleType == DoorHandleType.handle03 ? 4.0 : 8.0;
    return _boxQuads(
      Vec3(offset - thickness, -thickness, handleHeight - reach),
      Vec3(offset + thickness, thickness, handleHeight + reach),
      DoorMaterial.doorHandle,
    );
  }

  /// The glass geometry: a pane inside the opening for the glazed models, and
  /// nothing for the solid models.
  List<DoorQuad> glassQuads() {
    if (model == DoorModel.model1 ||
        model == DoorModel.model2 ||
        model == DoorModel.model3) {
      return const <DoorQuad>[];
    }
    final p = parameters.validated();
    final sf = p.frameSize;
    final leafWidth = p.frameWidth - sf * 2 - 1.5;
    final leafHeight = p.frameHeight - sf * 2 - 1.5;
    return _boxQuads(
      Vec3(-leafWidth * 0.35, -0.4, leafHeight * 0.3),
      Vec3(leafWidth * 0.35, 0.4, leafHeight * 0.9),
      DoorMaterial.glass,
    );
  }

  /// Every quad the door emits.
  List<DoorQuad> build() => <DoorQuad>[
        ...frameQuads(),
        ...leafQuads(),
        ...handleQuads(),
        ...glassQuads(),
      ];

  Map<String, dynamic> toJson() => <String, dynamic>{
        'model': model.name,
        'parameters': parameters.toJson(),
      };

  static ParametricDoor fromJson(Object? value) {
    if (value is! Map) return const ParametricDoor();
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    var model = DoorModel.model1;
    for (final candidate in DoorModel.values) {
      if (candidate.name == map['model']) model = candidate;
    }
    return ParametricDoor(
      model: model,
      parameters: DoorParameters.fromJson(map['parameters']),
    );
  }
}

/// The six axis-aligned faces of a box as quads.
List<DoorQuad> _boxQuads(Vec3 min, Vec3 max, DoorMaterial material) {
  final a = min;
  final b = max;
  return <DoorQuad>[
    // Front and back.
    DoorQuad(<Vec3>[
      Vec3(a.x, a.y, a.z),
      Vec3(b.x, a.y, a.z),
      Vec3(b.x, a.y, b.z),
      Vec3(a.x, a.y, b.z),
    ], material),
    DoorQuad(<Vec3>[
      Vec3(a.x, b.y, a.z),
      Vec3(b.x, b.y, a.z),
      Vec3(b.x, b.y, b.z),
      Vec3(a.x, b.y, b.z),
    ], material),
    // Left and right.
    DoorQuad(<Vec3>[
      Vec3(a.x, a.y, a.z),
      Vec3(a.x, b.y, a.z),
      Vec3(a.x, b.y, b.z),
      Vec3(a.x, a.y, b.z),
    ], material),
    DoorQuad(<Vec3>[
      Vec3(b.x, a.y, a.z),
      Vec3(b.x, b.y, a.z),
      Vec3(b.x, b.y, b.z),
      Vec3(b.x, a.y, b.z),
    ], material),
    // Floor and head.
    DoorQuad(<Vec3>[
      Vec3(a.x, a.y, a.z),
      Vec3(b.x, a.y, a.z),
      Vec3(b.x, b.y, a.z),
      Vec3(a.x, b.y, a.z),
    ], material),
    DoorQuad(<Vec3>[
      Vec3(a.x, a.y, b.z),
      Vec3(b.x, a.y, b.z),
      Vec3(b.x, b.y, b.z),
      Vec3(a.x, b.y, b.z),
    ], material),
  ];
}

/// The catalogue: the door models the blueprint palette offers.
class ParametricCatalogue {
  ParametricCatalogue._();

  /// The six models, in catalogue order.
  static const List<DoorModel> doorModels = DoorModel.values;

  /// The open directions a door offers, with the labels the form shows.
  static const Map<DoorOpenDirection, String> openDirectionLabels =
      <DoorOpenDirection, String>{
    DoorOpenDirection.right: 'Right',
    DoorOpenDirection.left: 'Left',
    DoorOpenDirection.bothSides: 'Both sides',
    DoorOpenDirection.noDoors: 'No doors',
  };

  /// The handle types a door offers, with the labels the form shows.
  static const Map<DoorHandleType, String> handleLabels =
      <DoorHandleType, String>{
    DoorHandleType.none: 'None',
    DoorHandleType.handle01: 'Handle 01',
    DoorHandleType.handle02: 'Handle 02',
    DoorHandleType.handle03: 'Handle 03',
    DoorHandleType.handle04: 'Handle 04',
  };

  /// Build a door from a plan item's kind.
  static ParametricDoor fromKind(String kind, {DoorParameters? parameters}) {
    var model = DoorModel.model1;
    for (final candidate in DoorModel.values) {
      if (kind == 'door_${candidate.name}' || kind == candidate.name) {
        model = candidate;
      }
    }
    return ParametricDoor(
      model: model,
      parameters: (parameters ?? const DoorParameters()).validated(),
    );
  }

  /// The bounding size of a door in centimetres.
  static (double, double, double) extent(DoorParameters parameters) {
    final p = parameters.validated();
    return (p.frameWidth, p.frameThickness, p.frameHeight);
  }

  /// The angle the leaf is drawn open at, in degrees, for the stage.
  static double openAngle(DoorOpenDirection direction) {
    switch (direction) {
      case DoorOpenDirection.right:
      case DoorOpenDirection.bothSides:
        return 45;
      case DoorOpenDirection.left:
        return -45;
      case DoorOpenDirection.noDoors:
        return 0;
    }
  }
}
