import 'dart:math' as math;

import 'package:flame/image_composition.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/material.dart';
import 'package:road_rash/math.dart';
import 'package:road_rash/road.dart';
import 'package:road_rash/sprites.dart';

extension CanvasExtension on Canvas {
  static final _paint = Paint()..isAntiAlias = false;
  static final _random = math.Random();

  void renderBackground({
    required double width,
    required double height,
    required Rect layer,
    double rotation = 0,
    double offset = 0,
    required Color color,
  }) {
    var imageW = layer.width / 2;
    var imageH = layer.height;

    var sourceX = layer.left + (layer.width * rotation).floorToDouble();
    var sourceY = layer.top;
    var sourceW = math.min(imageW, layer.left + layer.width - sourceX);
    var sourceH = imageH;
    final source = Rect.fromLTWH(sourceX, sourceY, sourceW, sourceH);

    var destX = 0.0;
    var destY = offset;
    var destW = (width * (sourceW / imageW)).floorToDouble();
    var destH = height;
    final dest = Rect.fromLTWH(destX, destY, destW, destH);

    drawRect(dest, _paint..color = color);

    // drawImageRect(image, source, dest, _paint);
    // if (sourceW < imageW) {
    //   ctx.drawImage(background, layer.x, sourceY, imageW-sourceW, sourceH, destW-1, destY, width-destW, destH);
    // }
  }

  void renderSegment({
    required int n,
    required double width,
    required int lanes,
    required Segment segment,
  }) {
    final x1 = segment.p1.screen.x;
    final y1 = segment.p1.screen.y;
    final w1 = segment.p1.screen.w;
    final x2 = segment.p2.screen.x;
    final y2 = segment.p2.screen.y;
    final w2 = segment.p2.screen.w;

    final r1 = rumbleWidth(w1, lanes),
        r2 = rumbleWidth(w2, lanes),
        l1 = laneMarkerWidth(w1, lanes),
        l2 = laneMarkerWidth(w2, lanes);

    // Draw ground
    // sprite.render(canvas, position: Vector2(0, y2), size: Vector2(width, y1-y2));
    drawRect(
      Rect.fromLTWH(0, y2, width, y1 - y2),
      _paint..color = Colors.green,
    );

    final lineColor = Colors.grey.shade500;

    final rubbleLeft = _polygon(
      x1 - w1 - r1,
      y1,
      x1 - w1,
      y1,
      x2 - w2,
      y2,
      x2 - w2 - r2,
      y2,
    );
    drawPath(rubbleLeft, _paint..color = lineColor);

    final rubbleRight = _polygon(
      x1 + w1 + r1,
      y1,
      x1 + w1,
      y1,
      x2 + w2,
      y2,
      x2 + w2 + r2,
      y2,
    );
    drawPath(rubbleRight, _paint..color = lineColor);

    final road = _polygon(x1 - w1, y1, x1 + w1, y1, x2 + w2, y2, x2 - w2, y2);
    drawPath(road, _paint..color = Colors.grey.shade600);
    // drawRect(road.getBounds(), _paint..color = Colors.red);

    if (true) {
      var lanew1 = w1 * 2 / lanes;
      var lanew2 = w2 * 2 / lanes;
      var lanex1 = x1 - w1 + lanew1;
      var lanex2 = x2 - w2 + lanew2;

      final lineColor = n % 4 == 0 ? Colors.white : Colors.grey.shade600;
      for (
        var lane = 1;
        lane < lanes;
        lanex1 += lanew1, lanex2 += lanew2, lane++
      ) {
        final polygon = _polygon(
          lanex1 - l1 / 2,
          y1,
          lanex1 + l1 / 2,
          y1,
          lanex2 + l2 / 2,
          y2,
          lanex2 - l2 / 2,
          y2,
        );

        drawPath(polygon, _paint..color = lineColor);
      }
    }
  }

  void renderSprite({
    required double width,
    required double height,
    required double resolution,
    required double roadWidth,
    required Sprite sprite,
    required double scale,
    required double destX,
    required double destY,
    double offsetX = 0,
    double offsetY = 0,
    double clipY = 0,
  }) {
    final destW =
        (sprite.src.width * scale * width / 2) * (Sprites.scale * roadWidth);
    final destH =
        (sprite.src.height * scale * width / 2) * (Sprites.scale * roadWidth);

    destX += (destW * offsetX);
    destY += (destH * offsetY);

    var clipH = clipY == 0 ? 0 : math.max(0, destY + destH - clipY);
    if (clipH < destH) {
      sprite.render(
        this,
        position: Vector2(destX, destY),
        size: Vector2(destW, destH - clipH),
      );
    }
  }

  void renderPlayer({
    required double width,
    required double height,
    required double resolution,
    required double roadWidth,
    required Sprite sprite,
    required double speedPercent,
    required double scale,
    required double destX,
    required double destY,
  }) {
    var bounce =
        (1.5 * _random.nextDouble() * speedPercent * resolution) *
        [-1, 1].random(_random);

    renderSprite(
      width: width,
      height: height,
      resolution: resolution,
      roadWidth: roadWidth,
      sprite: sprite,
      scale: scale,
      destX: destX,
      destY: destY + bounce,
      offsetX: -0.5,
      offsetY: -1.0,
    );
  }

  Path _polygon(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    double x4,
    double y4,
  ) {
    return Path()
      ..moveTo(x1, y1)
      ..lineTo(x2, y2)
      ..lineTo(x3, y3)
      ..lineTo(x4, y4)
      ..close();
  }
}
