import 'dart:math' as math;

import 'package:flame/extensions.dart';

int toInt(num obj, num def) {
  final x = obj.toInt();
  if (!x.isNaN) {
    return x;
  }
  if (x.isFinite) {
    return x;
  }

  return toInt(def, 0);
}

double increase(double start, double increment, double max) {
  return ((start + increment) % max + max) % max;
}

double accelerate(double v, double accel, double dt) {
  return v + (accel * dt);
}

double percentRemaining(double n, double total) => (n % total) / total;

double rumbleWidth(double projectedRoadWidth, int lanes) {
  return projectedRoadWidth / math.max(6, 2 * lanes);
}

double laneMarkerWidth(double projectedRoadWidth, int lanes) {
  return projectedRoadWidth / math.max(32, 8 * lanes);
}

double interpolate(double a, double b, double percent) {
  return a + (b - a) * percent;
}

double transIn(double a, double b, double percent) {
  return a + (b - a) * math.pow(percent, 2);
}

double transInOut(double a, double b, double percent) {
  return a + (b - a) * ((-math.cos(percent * math.pi) / 2) + 0.5);
}

typedef ProjectedPoint = ({Vector3 world, Vector3 camera, Vector4 screen});

void project(
  ProjectedPoint p, {
  required double cameraX,
  required double cameraY,
  required double cameraZ,
  required double cameraDepth,
  required double width,
  required double height,
  required double roadWidth,
}) {
  p.camera.x = p.world.x - cameraX;
  p.camera.y = p.world.y - cameraY;
  p.camera.z = p.world.z - cameraZ;

  p.screen.z = cameraDepth / p.camera.z;
  p.screen.x = ((width / 2) + (p.screen.z * p.camera.x * width / 2))
      .roundToDouble();
  p.screen.y = ((height / 2) - (p.screen.z * p.camera.y * height / 2))
      .roundToDouble();
  p.screen.w = ((p.screen.z * roadWidth * width / 2)).roundToDouble();
}

bool overlap(double x1, double w1, double x2, double w2, [double percent = 1]) {
  var half = percent / 2;
  var min1 = x1 - (w1 * half);
  var max1 = x1 + (w1 * half);
  var min2 = x2 - (w2 * half);
  var max2 = x2 + (w2 * half);
  return !((max1 < min2) || (min1 > max2));
}
