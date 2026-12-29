<!--
SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
SPDX-License-Identifier: Apache-2.0
-->

# Real8:FloorplanUI - the real8 floorplan package

## 1. Summary

The floorplan vocabulary of the real8 vertical: the plan model (corners,
walls, rooms, items), the geometry builder that extrudes a plan for the 3D
stage, the two-dimensional editor, the three-dimensional stage, the parametric
door catalogue, the item catalogue and the three-dimensional text labels.

## 2. Why this is a real8 package and not platform

A plan, a wall, a room, a door model, a door handle and a room label are
real-estate vocabulary. The platform package (`sentin8`) is shared by every
vertical and stays vertical-neutral: it carries the workspace host, the
device bridge, the page shell and the request queue, none of which mention a
listing or a room. This package lives in the real8 group so only real8
depends on it.

## 3. Modules

| Module | Contents |
|---|---|
| `lib/src/floorplan/plan_model.dart` | `Plan`, `PlanPoint`, `PlanWall`, `PlanRoom`, `PlanItem`, `Quad3D`, `Vec3`, `FloorGeometry` (floor, ceiling, wall and item quads) |
| `lib/src/floorplan/floorplan_editor.dart` | `Floorplan2DEditor`, `Floorplan3DStage` (item surface colouring and label sprites) |
| `lib/src/floorplan/parametric_door.dart` | `ParametricDoor` over six `DoorModel` values, `DoorParameters`, `DoorOpenDirection`, `DoorHandleType`, `RgbColor`, `ParametricCatalogue` |
| `lib/src/floorplan/item_catalogue.dart` | `ItemDefinition`, `ItemAttachment`, `ItemCatalogue` (doors, window, furniture) |
| `lib/src/floorplan/text3d.dart` | `Text3D`, `Text3DOptions`, `Text3DAlign`, `Text3DKind`, `RoomLabel` |

## 4. Usage

The consuming app depends on it through a path dependency:

```yaml
dependencies:
  real8_floorplan_ui:
    path: ../real8-floorplan-ui
```

The geometry builder is a pure function of the plan, so the rules are unit
tested without a GPU: a room's floor and ceiling, a wall's elevation, a
door's frame, leaf, handle and glass, and a label's resolved style.

## 5. Development

```sh
make test        # flutter test
make lint        # flutter analyze
make format      # dart format lib/ test/
```

## Full documentation

See the real8 group [DESIGN.md](../DESIGN.md) and the floorplan service
[README.md](../real8-floorplan/README.md).
