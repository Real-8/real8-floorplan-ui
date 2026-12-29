// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// Package smoke test: the barrel exports the plan model and the catalogue.
import 'package:flutter_test/flutter_test.dart';
import 'package:real8_floorplan_ui/real8_floorplan_ui.dart';

void main() {
  test('the plan model and the catalogue are exported', () {
    const plan = Plan(name: 'demo');
    expect(plan.name, 'demo');
    expect(ItemCatalogue.detectableCodes, isNotEmpty);
    expect(DoorModel.values.length, 6);
  });
}
