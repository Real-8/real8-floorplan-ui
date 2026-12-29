// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
// SPDX-License-Identifier: Apache-2.0

// Three-dimensional text labels: a label anchored in the plan at a point with
// a height, drawn by the 3D stage as a screen-aligned sprite.
//
// The Angular source carried the same options as a three.js Text2D with a
// canvas-backed texture (font, fill, shadow, padding, alignment, line height).
// Here the options are a value type and the label resolves to a text style,
// so the stage and the 2D editor read one description and a test can assert
// the resolved alignment without a canvas.

import 'package:flutter/material.dart';

import 'plan_model.dart';

/// The anchor of a text label relative to its own box.
enum Text3DAlign {
  /// Centred on the anchor.
  center,

  /// Left edge at the anchor.
  left,

  /// Right edge at the anchor.
  right,

  /// Top edge at the anchor.
  top,

  /// Top-left corner at the anchor.
  topLeft,

  /// Top-right corner at the anchor.
  topRight,

  /// Bottom edge at the anchor.
  bottom,

  /// Bottom-left corner at the anchor.
  bottomLeft,

  /// Bottom-right corner at the anchor.
  bottomRight,
}

/// How the label is drawn in the scene.
enum Text3DKind {
  /// A screen-aligned sprite that always faces the camera.
  sprite,

  /// A flat mesh that takes the scene lighting.
  mesh,
}

/// The options a text label carries (mirrors the Angular `TextOptions`).
class Text3DOptions {
  /// Font family.
  final String fontFamily;

  /// Font size in pixels.
  final double fontSize;

  /// Font weight.
  final FontWeight fontWeight;

  /// The text colour as a `#RRGGBB` string.
  final String fillStyle;

  /// The anchor.
  final Text3DAlign align;

  /// Whether the label is double sided.
  final bool doubleSided;

  /// Whether the label is antialiased.
  final bool antialias;

  /// Shadow colour as a `#RRGGBB` or `rgba(...)` string.
  final String shadowColor;

  /// Shadow blur radius in pixels.
  final double shadowBlur;

  /// Horizontal shadow offset in pixels.
  final double shadowOffsetX;

  /// Vertical shadow offset in pixels.
  final double shadowOffsetY;

  /// Line height multiplier.
  final double lineHeight;

  /// Background colour, or `transparent`.
  final String backgroundColor;

  /// Horizontal padding in pixels.
  final double horizontalPadding;

  /// Vertical padding in pixels.
  final double verticalPadding;

  const Text3DOptions({
    this.fontFamily = 'Arial',
    this.fontSize = 30,
    this.fontWeight = FontWeight.normal,
    this.fillStyle = '#FFFFFF',
    this.align = Text3DAlign.center,
    this.doubleSided = true,
    this.antialias = true,
    this.shadowColor = 'rgba(0, 0, 0, 0)',
    this.shadowBlur = 0,
    this.shadowOffsetX = 0,
    this.shadowOffsetY = 0,
    this.lineHeight = 1.2,
    this.backgroundColor = 'transparent',
    this.horizontalPadding = 0,
    this.verticalPadding = 0,
  });

  /// Parse the Angular `font` shorthand (`30px Arial`).
  static Text3DOptions fromFontShorthand(String shorthand) {
    final parts = shorthand.trim().split(RegExp(r'\s+'));
    if (parts.length == 2 && parts[0].endsWith('px')) {
      final size = double.tryParse(parts[0].substring(0, parts[0].length - 2));
      if (size != null) {
        return Text3DOptions(fontSize: size, fontFamily: parts[1]);
      }
    }
    return const Text3DOptions();
  }

  /// The `font` shorthand form.
  String get fontShorthand => '${fontSize.toStringAsFixed(0)}px $fontFamily';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'fontWeight': fontWeight.value,
        'fillStyle': fillStyle,
        'align': align.name,
        'doubleSided': doubleSided,
        'antialias': antialias,
        'shadowColor': shadowColor,
        'shadowBlur': shadowBlur,
        'shadowOffsetX': shadowOffsetX,
        'shadowOffsetY': shadowOffsetY,
        'lineHeight': lineHeight,
        'backgroundColor': backgroundColor,
        'horizontalPadding': horizontalPadding,
        'verticalPadding': verticalPadding,
      };

  static Text3DOptions fromJson(Object? value) {
    if (value is! Map) return const Text3DOptions();
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    var align = Text3DAlign.center;
    for (final candidate in Text3DAlign.values) {
      if (candidate.name == map['align']) align = candidate;
    }
    var weight = FontWeight.normal;
    for (final candidate in FontWeight.values) {
      if (candidate.value == map['fontWeight']) weight = candidate;
    }
    return Text3DOptions(
      fontFamily: '${map['fontFamily'] ?? 'Arial'}',
      fontSize: (map['fontSize'] as num?)?.toDouble() ?? 30,
      fontWeight: weight,
      fillStyle: '${map['fillStyle'] ?? '#FFFFFF'}',
      align: align,
      doubleSided: map['doubleSided'] != false,
      antialias: map['antialias'] != false,
      shadowColor: '${map['shadowColor'] ?? 'rgba(0, 0, 0, 0)'}',
      shadowBlur: (map['shadowBlur'] as num?)?.toDouble() ?? 0,
      shadowOffsetX: (map['shadowOffsetX'] as num?)?.toDouble() ?? 0,
      shadowOffsetY: (map['shadowOffsetY'] as num?)?.toDouble() ?? 0,
      lineHeight: (map['lineHeight'] as num?)?.toDouble() ?? 1.2,
      backgroundColor: '${map['backgroundColor'] ?? 'transparent'}',
      horizontalPadding: (map['horizontalPadding'] as num?)?.toDouble() ?? 0,
      verticalPadding: (map['verticalPadding'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// A text label anchored in a plan.
class Text3D {
  /// The label text.
  final String text;

  /// Where the label sits in plan space.
  final PlanPoint position;

  /// The elevation above the floor in centimetres.
  final double elevation;

  /// The label options.
  final Text3DOptions options;

  /// Whether the label is a sprite or a mesh.
  final Text3DKind kind;

  /// The rendered width in centimetres, when known.
  final double width;

  /// The rendered height in centimetres, when known.
  final double height;

  const Text3D({
    required this.text,
    required this.position,
    this.elevation = 100,
    this.options = const Text3DOptions(),
    this.kind = Text3DKind.sprite,
    this.width = 60,
    this.height = 16,
  });

  /// The text style the stage draws the label with.
  TextStyle style() => TextStyle(
        fontFamily: options.fontFamily,
        fontSize: options.fontSize,
        fontWeight: options.fontWeight,
        color: _color(options.fillStyle) ?? const Color(0xFFFFFFFF),
        height: options.lineHeight,
        shadows: options.shadowBlur > 0
            ? <Shadow>[
                Shadow(
                  color: _color(options.shadowColor) ?? const Color(0x00000000),
                  blurRadius: options.shadowBlur,
                  offset: Offset(options.shadowOffsetX, options.shadowOffsetY),
                ),
              ]
            : const <Shadow>[],
      );

  /// The alignment the stage anchors the box with.
  Alignment alignment() {
    switch (options.align) {
      case Text3DAlign.center:
        return Alignment.center;
      case Text3DAlign.left:
        return Alignment.centerLeft;
      case Text3DAlign.right:
        return Alignment.centerRight;
      case Text3DAlign.top:
        return Alignment.topCenter;
      case Text3DAlign.topLeft:
        return Alignment.topLeft;
      case Text3DAlign.topRight:
        return Alignment.topRight;
      case Text3DAlign.bottom:
        return Alignment.bottomCenter;
      case Text3DAlign.bottomLeft:
        return Alignment.bottomLeft;
      case Text3DAlign.bottomRight:
        return Alignment.bottomRight;
    }
  }

  /// The label box in plan space: the anchor adjusted by the alignment, the
  /// label's width and height, and the padding.
  List<PlanPoint> footprint() {
    final halfWidth = width * 0.5 + options.horizontalPadding * 0.1;
    final halfHeight = height * 0.5 + options.verticalPadding * 0.1;
    final a = alignment();
    final left = position.x + a.x * halfWidth;
    final top = position.y + a.y * halfHeight;
    return <PlanPoint>[
      PlanPoint(left - halfWidth, top - halfHeight),
      PlanPoint(left + halfWidth, top - halfHeight),
      PlanPoint(left + halfWidth, top + halfHeight),
      PlanPoint(left - halfWidth, top + halfHeight),
    ];
  }

  /// The label position in three dimensions.
  Vec3 anchor3d() => Vec3(position.x, position.y, elevation);

  /// A copy with new text.
  Text3D withText(String next) => Text3D(
        text: next,
        position: position,
        elevation: elevation,
        options: options,
        kind: kind,
        width: width,
        height: height,
      );

  /// A copy with new options.
  Text3D withOptions(Text3DOptions next) => Text3D(
        text: text,
        position: position,
        elevation: elevation,
        options: next,
        kind: kind,
        width: width,
        height: height,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'text': text,
        'position': position.toJson(),
        'elevation': elevation,
        'options': options.toJson(),
        'kind': kind.name,
        'width': width,
        'height': height,
      };

  static Text3D? fromJson(Object? value) {
    if (value is! Map) return null;
    final map = value.map((k, v) => MapEntry(k.toString(), v));
    var kind = Text3DKind.sprite;
    for (final candidate in Text3DKind.values) {
      if (candidate.name == map['kind']) kind = candidate;
    }
    return Text3D(
      text: '${map['text'] ?? ''}',
      position: PlanPoint.fromJson(map['position']),
      elevation: (map['elevation'] as num?)?.toDouble() ?? 100,
      options: Text3DOptions.fromJson(map['options']),
      kind: kind,
      width: (map['width'] as num?)?.toDouble() ?? 60,
      height: (map['height'] as num?)?.toDouble() ?? 16,
    );
  }
}

/// The default label factory: a room name at the room centre.
class RoomLabel {
  RoomLabel._();

  /// Build the label for a room at its centroid.
  static Text3D forRoom({
    required String name,
    required List<PlanPoint> corners,
    double elevation = 100,
    Text3DOptions options = const Text3DOptions(
      fontSize: 22,
      fillStyle: '#222222',
    ),
  }) {
    if (corners.isEmpty) {
      return Text3D(
        text: name,
        position: const PlanPoint(0, 0),
        elevation: elevation,
        options: options,
      );
    }
    var sumX = 0.0;
    var sumY = 0.0;
    for (final corner in corners) {
      sumX += corner.x;
      sumY += corner.y;
    }
    final centre = PlanPoint(sumX / corners.length, sumY / corners.length);
    return Text3D(
      text: name,
      position: centre,
      elevation: elevation,
      options: options,
      width: name.length * options.fontSize * 0.3,
      height: options.fontSize * options.lineHeight,
    );
  }
}

/// Parse a `#RRGGBB` or `rgba(r, g, b, a)` colour string.
Color? _color(String text) {
  final value = text.trim();
  if (value.startsWith('#')) {
    final hex = value.substring(1);
    if (hex.length == 6) {
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) return Color(0xFF000000 | parsed);
    }
    if (hex.length == 8) {
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return null;
  }
  final match = RegExp(r'rgba?\(([^)]+)\)').firstMatch(value);
  if (match == null) return null;
  final parts = match
      .group(1)!
      .split(',')
      .map((part) => double.tryParse(part.trim()) ?? 0)
      .toList();
  if (parts.length < 3) return null;
  final alpha =
      parts.length >= 4 ? (parts[3].clamp(0.0, 1.0) * 255).round() : 255;
  return Color.fromARGB(
    alpha,
    parts[0].clamp(0.0, 255.0).round(),
    parts[1].clamp(0.0, 255.0).round(),
    parts[2].clamp(0.0, 255.0).round(),
  );
}
