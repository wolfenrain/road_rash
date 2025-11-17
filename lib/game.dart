import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:road_rash/canvas_extension.dart';
import 'package:road_rash/math.dart';
import 'package:road_rash/game_objects.dart';
import 'package:road_rash/road.dart';
import 'package:road_rash/sprites.dart';

class RoadRashGame extends FlameGame<RoadRashLevel>
    with HasKeyboardHandlerComponents {
  RoadRashGame() : super(world: RoadRashLevel());

  bool accelerating = false;
  bool braking = false;
  bool steeringLeft = false;
  bool steeringRight = false;

  @override
  FutureOr<void> onLoad() {
    camera.viewfinder.position = size / 2;

    if (kDebugMode) {
      // Adding FPS component delayed to the top left,
      // taking view spacing into account.
      Future.delayed(Duration(seconds: 2)).then((_) {
        final mq = MediaQuery.of(buildContext!);
        camera.viewport.add(
          FpsTextComponent(
            position: Vector2(mq.viewPadding.left, mq.viewPadding.top),
          ),
        );
      });
    }

    return super.onLoad();
  }

  @override
  void onGameResize(Vector2 size) {
    camera.viewfinder.position = size / 2;
    super.onGameResize(size);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    super.onKeyEvent(event, keysPressed);

    const acceleratingKeys = [LogicalKeyboardKey.keyW];
    const breakingKeys = [LogicalKeyboardKey.keyS];
    const steeringLeftKeys = [LogicalKeyboardKey.keyA];
    const steeringRightKeys = [LogicalKeyboardKey.keyD];

    if (event is KeyDownEvent && acceleratingKeys.contains(event.logicalKey)) {
      accelerating = true;
    } else if (event is KeyDownEvent &&
        breakingKeys.contains(event.logicalKey)) {
      braking = true;
    } else if (event is KeyDownEvent &&
        steeringLeftKeys.contains(event.logicalKey)) {
      steeringLeft = true;
    } else if (event is KeyDownEvent &&
        steeringRightKeys.contains(event.logicalKey)) {
      steeringRight = true;
    }

    if (event is KeyUpEvent && acceleratingKeys.contains(event.logicalKey)) {
      accelerating = false;
    } else if (event is KeyUpEvent && breakingKeys.contains(event.logicalKey)) {
      braking = false;
    } else if (event is KeyUpEvent &&
        steeringLeftKeys.contains(event.logicalKey)) {
      steeringLeft = false;
    } else if (event is KeyUpEvent &&
        steeringRightKeys.contains(event.logicalKey)) {
      steeringRight = false;
    }

    return KeyEventResult.handled;
  }
}

class RoadRashLevel extends World with HasGameReference<RoadRashGame> {
  RoadRashLevel();

  late final Road road;

  double distanceTraveled = 0;
  double currentSpeed = 0;
  bool crossedFinish = false;

  late final SpriteSheet _biker;
  late final Biker player;

  static const drawDistance = 1000;
  static const fieldOfView = 100;
  static final cameraDepth = 1 / math.tan((fieldOfView / 2) * math.pi / 180);
  static const cameraHeight = 1000;

  static const skySpeed = 0.001;
  static const hillSpeed = 0.002;
  static const treeSpeed = 0.003;
  var skyOffset = 0.0;
  var hillOffset = 0.0;
  var treeOffset = 0.0;

  static const centrifugal = 0.3;

  /// Get the default width of the player, used for collision detection.
  double get playerWidth => getSprite(player, 0).src.width * Sprites.scale;

  /// Get the sprite that corresponds to an [object] and the [direction].
  Sprite getSprite(GameObject object, int direction) {
    return switch (object) {
      Biker() => switch (direction) {
        == 0 => _biker.getSprite(0, 0), // Forward
        <= -1 => _biker.getSprite(0, 1), // Left
        >= 1 => _biker.getSprite(0, 2), // Right
        _ => throw UnsupportedError('$direction'),
      },
    };
  }

  @override
  FutureOr<void> onLoad() async {
    road = Road(lanes: 2, width: 2000, segmentLength: 200);
    player = Biker(
      offset: 0,
      z: cameraHeight * cameraDepth,
      maxSpeed: road.segmentLength / (1 / 60),
    );

    _biker = SpriteSheet(
      image: await game.images.load('biker.png'),
      srcSize: Vector2(25, 50),
    );

    return super.onLoad();
  }

  @override
  void update(double dt) {
    // Engine values
    final acceleration = player.maxSpeed * 0.2;
    final breaking = -player.maxSpeed;

    var playerSegment = road.segmentAt(distanceTraveled + player.position.z);
    var speedPercent = currentSpeed / player.maxSpeed;

    final onRoad = playerSegment.onRoadLimit(player.maxSpeed);
    final offRoad = playerSegment.offRoadLimit(player.maxSpeed);

    distanceTraveled = increase(
      distanceTraveled,
      currentSpeed * dt,
      road.trackLength,
    );
    // currentPosition += dt * speed;

    // if (currentPosition > road.trackLength) {
    //   crossFinish = true;
    // }
    crossedFinish = false;

    skyOffset = increase(
      skyOffset,
      skySpeed * playerSegment.curve * speedPercent,
      1,
    );
    hillOffset = increase(
      hillOffset,
      hillSpeed * playerSegment.curve * speedPercent,
      1,
    );
    treeOffset = increase(
      treeOffset,
      treeSpeed * playerSegment.curve * speedPercent,
      1,
    );

    // Update the road
    road.update(dt, this, playerSegment);

    if (!crossedFinish) {
      final dx = 2 * speedPercent * dt;
      if (game.steeringLeft) {
        player.position.x -= dx;
      } else if (game.steeringRight) {
        player.position.x += dx;
      }

      player.position.x -=
          (dx * speedPercent * playerSegment.curve * centrifugal);

      if (game.accelerating) {
        currentSpeed = accelerate(currentSpeed, acceleration, dt);
      } else if (game.braking) {
        currentSpeed = accelerate(currentSpeed, breaking, dt);
      }
    } else {
      currentSpeed = 0;
    }

    // Decelerate based on if on road or off road
    if (((player.position.x < -1) || (player.position.x > 1)) &&
        (currentSpeed > offRoad.limit)) {
      currentSpeed = accelerate(currentSpeed, offRoad.deceleration, dt);
    } else {
      if (!game.accelerating) {
        currentSpeed = accelerate(currentSpeed, onRoad.deceleration, dt);
      }
    }

    if ((player.position.x < -1) || (player.position.x > 1)) {
      for (final object in playerSegment.statics) {
        final spriteWidth = getSprite(object, 0).src.width * Sprites.scale;
        if (overlap(
          player.position.x,
          playerWidth,
          object.position.x +
              spriteWidth / 2 * (object.position.x > 0 ? 1 : -1),
          spriteWidth,
        )) {
          currentSpeed = player.maxSpeed / 5;
          distanceTraveled = increase(
            playerSegment.p1.world.z,
            -player.position.z,
            road.trackLength,
          );
          break;
        }
      }
    }

    for (final object in playerSegment.objects) {
      final sprite = getSprite(object, 0);
      final objectWidth = sprite.src.width * Sprites.scale;
      if (currentSpeed > object.maxSpeed) {
        // Crashing against something
        if (overlap(
          player.position.x,
          playerWidth,
          object.position.x,
          objectWidth,
          0.8,
        )) {
          // TODO: add input events here to do prevent actually hitting:
          // if (player.x < object.offset && someKeyIsDown) {
          //   // Do action like move the object
          //   object.offset += 0.5;
          // }

          currentSpeed = object.maxSpeed * (object.maxSpeed / currentSpeed);
          distanceTraveled = increase(
            object.position.z,
            -player.position.z,
            road.trackLength,
          );
          break;
        }
      }
    }

    player.position.x = math.max(-2, math.min(player.position.x, 2));
    currentSpeed = math.max(0, math.min(currentSpeed, player.maxSpeed));
  }

  @override
  void render(Canvas canvas) {
    final width = game.size.x;
    final height = game.size.y;
    final resolution = height / 480;

    final baseSegment = road.segmentAt(distanceTraveled);
    final basePercent = percentRemaining(distanceTraveled, road.segmentLength);

    final playerSegment = road.segmentAt(distanceTraveled + player.position.z);
    final playerPercent = percentRemaining(
      distanceTraveled + player.position.z,
      road.segmentLength,
    );
    final playerY = interpolate(
      playerSegment.p1.world.y,
      playerSegment.p2.world.y,
      playerPercent,
    );
    var maxy = height;

    var x = 0.0;
    var dx = -(baseSegment.curve * basePercent);

    // Sky
    canvas.renderBackground(
      width: width,
      height: height,
      layer: Rect.fromLTWH(5, 495, width, height),
      // rotation: skyOffset,
      offset: resolution * skySpeed * playerY,
      color: const Color.fromARGB(255, 98, 198, 245),
    );

    // // Hills
    // canvas.renderBackground(
    //   width: width,
    //   height: height,
    //   layer: Rect.fromLTWH(10, 5, width, height),
    //   // rotation: hillOffset,
    //   offset: resolution * hillSpeed * playerY,
    //   color: Colors.green,
    // );

    // // Trees
    // canvas.renderBackground(
    //   width: width,
    //   height: height,
    //   layer: Rect.fromLTWH(5, 985, width, height),
    //   // rotation: treeOffset,
    //   offset: resolution * treeSpeed * playerY,
    //   color: Colors.yellow,
    // );

    for (final segment in road.segments(distanceTraveled, drawDistance)) {
      final looped = segment.index < baseSegment.index;
      segment.clip = maxy;

      project(
        segment.p1,
        cameraX: (player.position.x * road.width) - x,
        cameraY: playerY + cameraHeight,
        cameraZ: distanceTraveled - (looped ? road.trackLength : 0),
        cameraDepth: cameraDepth,
        width: width,
        height: height,
        roadWidth: road.width,
      );
      project(
        segment.p2,
        cameraX: (player.position.x * road.width) - x - dx,
        cameraY: playerY + cameraHeight,
        cameraZ: distanceTraveled - (looped ? road.trackLength : 0),
        cameraDepth: cameraDepth,
        width: width,
        height: height,
        roadWidth: road.width,
      );

      x += dx;
      dx += segment.curve;

      if ((segment.p1.camera.z <= cameraDepth) ||
          (segment.p2.screen.y >= segment.p1.screen.y) ||
          (segment.p2.screen.y >= maxy)) {
        continue;
      }

      canvas.renderSegment(
        n: segment.index,
        width: width,
        lanes: road.lanes,
        segment: segment,
      );

      maxy = segment.p1.screen.y;
    }

    for (final segment in road.segments(
      distanceTraveled,
      drawDistance,
      inReverse: true,
    )) {
      for (final object in segment.objects) {
        final sprite = getSprite(object, 0);
        final spriteScale = interpolate(
          segment.p1.screen.z,
          segment.p2.screen.z,
          object.percent,
        );
        final spriteX =
            interpolate(
              segment.p1.screen.x,
              segment.p2.screen.x,
              object.percent,
            ) +
            (spriteScale * object.position.x * road.width * width / 2);
        final spriteY = interpolate(
          segment.p1.screen.y,
          segment.p2.screen.y,
          object.percent,
        );

        canvas.renderSprite(
          width: width,
          height: height,
          resolution: resolution,
          roadWidth: road.width,
          sprite: sprite,
          scale: spriteScale,
          destX: spriteX,
          destY: spriteY,
          offsetX: -0.5,
          offsetY: -1,
          clipY: segment.clip,
        );
      }

      for (final object in segment.statics) {
        final spriteScale = 4 * segment.p1.screen.z;

        final spriteX =
            segment.p1.screen.x +
            (spriteScale * object.position.x * road.width * width / 2);
        final spriteY = segment.p1.screen.y;

        canvas.renderSprite(
          width: width,
          height: height,
          resolution: resolution,
          roadWidth: road.width,
          sprite: getSprite(object, 0),
          scale: spriteScale,
          destX: spriteX,
          destY: spriteY,
          offsetX: object.position.x < 0 ? -1 : 0,
          offsetY: -1,
          clipY: segment.clip,
        );
      }

      if (segment == playerSegment) {
        canvas.renderPlayer(
          width: width,
          height: height,
          resolution: resolution,
          roadWidth: road.width,
          sprite: getSprite(
            player,
            game.steeringLeft
                ? -1
                : game.steeringRight
                ? 1
                : 0,
          ),
          speedPercent: currentSpeed / player.maxSpeed,
          scale: cameraDepth / player.position.z,
          destX: width / 2,
          destY:
              (height / 2) -
              (cameraDepth /
                  player.position.z *
                  interpolate(
                    playerSegment.p1.camera.y,
                    playerSegment.p2.camera.y,
                    playerPercent,
                  ) *
                  height /
                  2),
        );
      }
    }

    // speedoMeter(speed);
    // displayRank(rank, bikes.length + 1);
  }
}
