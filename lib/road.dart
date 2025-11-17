import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/image_composition.dart';
import 'package:road_rash/game.dart';
import 'package:road_rash/math.dart';
import 'package:road_rash/game_objects.dart';

class Road {
  Road._({
    required this.lanes,
    required this.width,
    required this.segmentLength,
  }) : _segments = [],
       objects = [];

  factory Road({
    int lanes = 2,
    required double width,
    double segmentLength = 200,
  }) {
    final road = Road._(
      lanes: lanes,
      width: width,
      segmentLength: segmentLength,
    );

    road.addStraight(25 / 2);
    road.addStraight();
    road.addStraight();
    road.addStraight();
    road.addHill(25, 20);
    road.addLowRollingHills();
    road.addCurve(50, 4, curve: 20);
    road.addLowRollingHills();
    road.addCurve(100, 4, curve: 40);
    road.addStraight();
    road.addCurve(100, -4, curve: 40);
    road.addHill(100, 60);
    road.addCurve(100, 4, curve: -20);
    road.addHill(100, -40);
    road.addStraight();
    road.addDownhillToEnd();

    final rnd = Random();

    // Place moveable objects at the start.
    for (var i = 0; i < 2; i++) {
      final offset = rnd.nextDouble() + [-0.8, 0.8].random(rnd);

      road.addBiker(maxSpeed: 10000.0 * 0.8, offset: offset);
    }

    // Randomly place objects on the road.
    for (var i = 0; i < 2; i++) {
      final offset = rnd.nextDouble() + [-0.8, 0.8].random(rnd);
      final z =
          (rnd.nextDouble() * road._segments.length).floorToDouble() *
          road.segmentLength;

      road.addBiker(maxSpeed: 10000.0 * 0.25, offset: offset, z: z);
    }

    return road;
  }

  final int lanes;

  final double width;

  final double segmentLength;

  List<Segment> get segmentss => _segments;
  final List<Segment> _segments;

  final List<MovingObject> objects;

  double get lastY => _segments.lastOrNull?.p2.world.y ?? 0;

  double get trackLength => _segments.length * segmentLength;

  Iterable<Segment> segments(
    double start,
    int till, {
    bool inReverse = false,
  }) sync* {
    final startSegment = segmentAt(start);

    if (inReverse) {
      for (var n = (till - 1); n > 0; n--) {
        yield _segments[(startSegment.index + n) % _segments.length];
      }
    } else {
      for (var n = 0; n < till; n++) {
        yield _segments[(startSegment.index + n) % _segments.length];
      }
    }
  }

  Segment segmentAt(double z) {
    return _segments[(z / segmentLength).floor() % _segments.length];
  }

  void _addSegment(double curve, double y) {
    final n = _segments.length;

    _segments.add(
      Segment(
        index: n,
        p1: (
          world: Vector3(0, lastY, n * segmentLength),
          camera: Vector3.zero(),
          screen: Vector4.zero(),
        ),
        p2: (
          world: Vector3(0, y, (n + 1) * segmentLength),
          camera: Vector3.zero(),
          screen: Vector4.zero(),
        ),
        curve: curve,
      ),
    );
  }

  void _addRoad(
    double enter,
    double hold,
    double leave, {
    double curve = 0,
    double y = 0,
  }) {
    var startY = lastY;
    var endY = startY + (toInt(y, 0) * segmentLength);
    var total = enter + hold + leave;
    for (var n = 0; n < enter; n++) {
      _addSegment(
        transIn(0, curve, n / enter),
        transInOut(startY, endY, n / total),
      );
    }
    for (var n = 0; n < hold; n++) {
      _addSegment(curve, transInOut(startY, endY, (enter + n) / total));
    }
    for (var n = 0; n < leave; n++) {
      _addSegment(
        transInOut(curve, 0, n / leave),
        transInOut(startY, endY, (enter + hold + n) / total),
      );
    }
  }

  void addStraight([double length = 50]) {
    _addRoad(length, length, length);
  }

  void addHill(double x, double height) {
    _addRoad(x, x, x, curve: 0, y: height);
  }

  void addCurve(double x, double height, {double curve = 4}) {
    _addRoad(x, x, x, y: height, curve: curve);
  }

  void addLowRollingHills([double x = 25, double height = 20]) {
    _addRoad(x, x, x, y: height / 2);
    _addRoad(x, x, x, y: -height);
    _addRoad(x, x, x, y: height);
    _addRoad(x, x, x, y: 0);
    _addRoad(x, x, x, y: height / 2);
    _addRoad(x, x, x, y: 0);
  }

  void addSCurves() {
    _addRoad(50, 50, 50, curve: -2, y: 0);
    _addRoad(50, 50, 50, curve: 4, y: 40);
    _addRoad(50, 50, 50, curve: 2, y: -20);
    _addRoad(50, 50, 50, curve: -2, y: 40);
    _addRoad(50, 50, 50, curve: -4, y: -40);
  }

  void addDownhillToEnd([double x = 200]) {
    _addRoad(x, x, x, curve: -2, y: -lastY / segmentLength);
  }

  void addBiker({required double maxSpeed, required double offset, double? z}) {
    final zPosition =
        z ??
        (RoadRashLevel.cameraHeight * RoadRashLevel.cameraDepth) +
            5 * segmentLength;

    final object = Biker(
      z: zPosition,
      offset: offset,
      maxSpeed: maxSpeed,
      percent: 0,
    );

    final segment = segmentAt(object.position.z);
    segment.objects.add(object);
    objects.add(object);
  }

  void update(double dt, RoadRashLevel level, Segment playerSegment) {
    for (final object in objects) {
      final oldSegment = segmentAt(object.position.z);

      object.position.x += object.getDirection(level, this, playerSegment);
      object.position.z = increase(
        object.position.z,
        dt * object.maxSpeed,
        trackLength,
      );
      object.percent = percentRemaining(object.position.z, segmentLength);

      if (object is Biker && object != level.player) {
        // TODO: add some movement logic here
        // object.offset -= Random().nextDoubleBetween(-0.5, 0.5) * dt;
      }

      final newSegment = segmentAt(object.position.z);
      if (oldSegment.index != newSegment.index) {
        final index = oldSegment.objects.indexOf(object);
        oldSegment.objects.removeAt(index);
        newSegment.objects.add(object);
      }
    }
  }
}

class Segment {
  Segment({
    required this.index,
    required this.p1,
    required this.p2,
    required this.curve,
  }) : statics = [],
       objects = [],
       clip = 0;

  final int index;

  final ProjectedPoint p1;

  final ProjectedPoint p2;

  final double curve;

  final List<StaticObject> statics;

  final List<MovingObject> objects;

  double clip;

  ({double limit, double deceleration}) onRoadLimit(double maxSpeed) {
    return (limit: maxSpeed, deceleration: -maxSpeed * 0.20);
  }

  ({double limit, double deceleration}) offRoadLimit(double maxSpeed) {
    return (limit: maxSpeed * 0.25, deceleration: -maxSpeed * 0.5);
  }
}
