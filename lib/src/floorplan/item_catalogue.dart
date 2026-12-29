// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// The blueprint item catalogue: the item kinds the floorplan editor places,
// the surface each one attaches to, and the placement rules a wall-bound item
// obeys.
//
// The Angular source had one class per attachment (FloorItem, WallItem,
// InWallItem, OnFloorItem, WallFloorItem, InWallFloorItem, RoofItem) plus a
// factory keyed by a numeric item type. Here the same distinctions are a
// sealed value type plus a catalogue row, so the editor and the stage share
// one description of where an item may live.

import 'plan_model.dart';
import 'parametric_door.dart';

/// The surface an item attaches to.
enum ItemAttachment {
  /// Placed on the floor, free to rotate and move.
  onFloor,

  /// Placed against a wall, flush with it.
  onWall,

  /// Cut into a wall (a door or a window opening).
  inWall,

  /// Sits on the floor against a wall (a cabinet against a wall).
  wallFloor,

  /// Cut into a wall and resting on the floor (a door).
  inWallFloor,

  /// Mounted on the roof.
  roof,

  /// A free item with no attachment (a marker).
  free,
}

/// One catalogue item the editor can place.
class ItemDefinition {
  /// The stable item code the editor and the API use.
  final String code;

  /// The label the palette shows.
  final String label;

  /// The attachment the item obeys.
  final ItemAttachment attachment;

  /// The default width in centimetres.
  final double width;

  /// The default depth in centimetres.
  final double depth;

  /// The default height in centimetres (elevation is 0).
  final double height;

  /// The default elevation above the floor in centimetres.
  final double elevation;

  /// The material key the stage resolves to a colour or texture.
  final String material;

  /// Whether the item is a parametric model (a door) rather than a fixed mesh.
  final bool parametric;

  /// The door model this item places, when [parametric] is true.
  final DoorModel? doorModel;

  const ItemDefinition({
    required this.code,
    required this.label,
    required this.attachment,
    this.width = 80,
    this.depth = 40,
    this.height = 80,
    this.elevation = 0,
    this.material = 'default',
    this.parametric = false,
    this.doorModel,
  });

  /// Whether the item must sit against a wall.
  bool get needsWall =>
      attachment == ItemAttachment.onWall ||
      attachment == ItemAttachment.inWall ||
      attachment == ItemAttachment.wallFloor ||
      attachment == ItemAttachment.inWallFloor;

  /// Whether the item may rotate freely about its vertical axis.
  bool get rotatesFreely => attachment == ItemAttachment.onFloor;

  /// Whether the item is cut into a wall opening.
  bool get cutsWall =>
      attachment == ItemAttachment.inWall ||
      attachment == ItemAttachment.inWallFloor;

  /// The door this item places, or `null` for a fixed-mesh item.
  ParametricDoor? door() {
    final model = doorModel;
    if (model == null) return null;
    return ParametricDoor(model: model);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        'label': label,
        'attachment': attachment.name,
        'width': width,
        'depth': depth,
        'height': height,
        'elevation': elevation,
        'material': material,
        'parametric': parametric,
        if (doorModel != null) 'doorModel': doorModel!.name,
      };

  static ItemDefinition? fromJson(Object? value) {
    if (value is! Map) return null;
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    final code = map['code'];
    if (code is! String) return null;
    var attachment = ItemAttachment.onFloor;
    for (final candidate in ItemAttachment.values) {
      if (candidate.name == map['attachment']) attachment = candidate;
    }
    DoorModel? doorModel;
    for (final candidate in DoorModel.values) {
      if (candidate.name == map['doorModel']) doorModel = candidate;
    }
    return ItemDefinition(
      code: code,
      label: '${map['label'] ?? code}',
      attachment: attachment,
      width: (map['width'] as num?)?.toDouble() ?? 80,
      depth: (map['depth'] as num?)?.toDouble() ?? 40,
      height: (map['height'] as num?)?.toDouble() ?? 80,
      elevation: (map['elevation'] as num?)?.toDouble() ?? 0,
      material: '${map['material'] ?? 'default'}',
      parametric: map['parametric'] == true,
      doorModel: doorModel,
    );
  }
}

/// The palette the floorplan editor and the stage read.
class ItemCatalogue {
  ItemCatalogue._();

  /// The six door models, one item each.
  static final List<ItemDefinition> doors = <ItemDefinition>[
    for (final model in DoorModel.values)
      ItemDefinition(
        code: 'door_${model.name}',
        label: 'Door ${model.index + 1}',
        attachment: ItemAttachment.inWallFloor,
        width: 100,
        depth: 20,
        height: 200,
        material: 'door_frame',
        parametric: true,
        doorModel: model,
      ),
  ];

  /// The window item, cut into a wall above the floor.
  static const ItemDefinition window = ItemDefinition(
    code: 'window1',
    label: 'Window',
    attachment: ItemAttachment.inWall,
    width: 120,
    depth: 12,
    height: 120,
    elevation: 90,
    material: 'window_frame',
  );

  /// The furniture the detection models can report, with the defaults the
  /// editor places them at.
  static const List<ItemDefinition> furniture = <ItemDefinition>[
    ItemDefinition(
      code: 'sofa1',
      label: 'Sofa',
      attachment: ItemAttachment.onFloor,
      width: 200,
      depth: 90,
      height: 80,
      material: 'fabric',
    ),
    ItemDefinition(
      code: 'sofa2',
      label: 'Corner sofa',
      attachment: ItemAttachment.onFloor,
      width: 240,
      depth: 180,
      height: 80,
      material: 'fabric',
    ),
    ItemDefinition(
      code: 'armchair',
      label: 'Armchair',
      attachment: ItemAttachment.onFloor,
      width: 90,
      depth: 90,
      height: 85,
      material: 'fabric',
    ),
    ItemDefinition(
      code: 'table1',
      label: 'Dining table',
      attachment: ItemAttachment.onFloor,
      width: 180,
      depth: 95,
      height: 75,
      material: 'wood',
    ),
    ItemDefinition(
      code: 'table2',
      label: 'Coffee table',
      attachment: ItemAttachment.onFloor,
      width: 110,
      depth: 60,
      height: 45,
      material: 'wood',
    ),
    ItemDefinition(
      code: 'table3',
      label: 'Side table',
      attachment: ItemAttachment.onFloor,
      width: 50,
      depth: 50,
      height: 55,
      material: 'wood',
    ),
    ItemDefinition(
      code: 'bed',
      label: 'Bed',
      attachment: ItemAttachment.onFloor,
      width: 160,
      depth: 200,
      height: 50,
      material: 'fabric',
    ),
    ItemDefinition(
      code: 'tub',
      label: 'Bathtub',
      attachment: ItemAttachment.onFloor,
      width: 170,
      depth: 75,
      height: 55,
      material: 'ceramic',
    ),
    ItemDefinition(
      code: 'sink1',
      label: 'Kitchen sink',
      attachment: ItemAttachment.wallFloor,
      width: 80,
      depth: 60,
      height: 90,
      material: 'steel',
    ),
    ItemDefinition(
      code: 'sink2',
      label: 'Bathroom sink',
      attachment: ItemAttachment.onWall,
      width: 60,
      depth: 45,
      height: 20,
      elevation: 80,
      material: 'ceramic',
    ),
    ItemDefinition(
      code: 'sink3',
      label: 'Vanity',
      attachment: ItemAttachment.wallFloor,
      width: 100,
      depth: 50,
      height: 85,
      material: 'wood',
    ),
    ItemDefinition(
      code: 'sink4',
      label: 'Utility sink',
      attachment: ItemAttachment.wallFloor,
      width: 60,
      depth: 55,
      height: 85,
      material: 'steel',
    ),
    ItemDefinition(
      code: 'cabinet',
      label: 'Cabinet',
      attachment: ItemAttachment.wallFloor,
      width: 90,
      depth: 60,
      height: 200,
      material: 'wood',
    ),
  ];

  /// Every item the catalogue declares.
  static List<ItemDefinition> get all => <ItemDefinition>[
        ...doors,
        window,
        ...furniture,
      ];

  /// Look one item up by code.
  static ItemDefinition? byCode(String code) {
    for (final item in all) {
      if (item.code == code) return item;
    }
    return null;
  }

  /// The item codes a detection model can report, as the floorplan service
  /// registers them.
  static List<String> get detectableCodes => <String>[
        ...doors.map((d) => d.code),
        window.code,
        ...furniture.map((f) => f.code),
      ];

  /// Whether a label a detection model reported maps to a catalogue item.
  static bool isKnownLabel(String label) => byCode(label) != null;

  /// The item a detection label maps to, or `null`.
  static ItemDefinition? fromLabel(String label) => byCode(label);

  /// A [PlanItem] built from a catalogue row at the given position.
  static PlanItem place(
    ItemDefinition definition, {
    required String room,
    required PlanPoint position,
    double rotation = 0,
  }) =>
      PlanItem(
        kind: definition.code,
        room: room,
        position: position,
        rotation: rotation,
        width: definition.width,
        depth: definition.depth,
        elevation: definition.elevation,
      );
}
