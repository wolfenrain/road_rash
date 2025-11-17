import 'package:flame/extensions.dart';
import 'package:road_rash/game.dart';
import 'package:road_rash/math.dart';
import 'package:road_rash/road.dart';
import 'package:road_rash/sprites.dart';

sealed class GameObject {
  GameObject({required this.position});

  final Vector3 position;
}

sealed class MovingObject extends GameObject {
  MovingObject({
    required double offset,
    required double z,
    required this.maxSpeed,
    this.percent = 0,
  }) : super(position: Vector3(offset, 0, z));

  final double maxSpeed;

  double percent;

  double getDirection(RoadRashLevel level, Road road, Segment playerSegment) {
    final sprite = level.getSprite(this, 0);
    final currentSegment = road.segmentAt(position.z);
    final objectWidth = sprite.src.width * Sprites.scale;

    const lookahead = 20;

    // Only do stuff when insight.
    if ((currentSegment.index - playerSegment.index) >
        RoadRashLevel.drawDistance) {
      return 0;
    }

    for (var i = 1; i < lookahead; i++) {
      final segment =
          road.segmentss[(currentSegment.index + i) % road.segmentss.length];

      if ((segment.index == playerSegment.index) &&
          (maxSpeed > level.currentSpeed) &&
          (overlap(
            level.player.position.x,
            level.playerWidth,
            position.x,
            objectWidth,
            1.2,
          ))) {
        late double dir;
        if (level.player.position.x > 0.5) {
          dir = -1;
        } else if (level.player.position.x < -0.5) {
          dir = 1;
        } else {
          dir = (position.x > level.player.position.x) ? 1 : -1;
        }
        return dir * 1 / i * (maxSpeed - level.currentSpeed) / maxSpeed;
      }

      for (final other in segment.objects) {
        final otherSprite = level.getSprite(other, 0);
        final otherWidth = otherSprite.src.width * Sprites.scale;
        if ((maxSpeed > other.maxSpeed) &&
            overlap(
              position.x,
              objectWidth,
              other.position.x,
              otherWidth,
              1.2,
            )) {
          late double dir;
          if (other.position.x > 0.5) {
            dir = -1;
          } else if (other.position.x < -0.5) {
            dir = 1;
          } else {
            dir = (position.x > other.position.x) ? 1 : -1;
          }
          return dir * 1 / i * (maxSpeed - other.maxSpeed) / maxSpeed;
        }
      }
    }

    if (position.x < -0.9) {
      return 0.1;
    } else if (position.x > 0.9) {
      return -0.1;
    }
    return 0;
  }
}

sealed class StaticObject extends GameObject {
  StaticObject({required super.position});
}

class Biker extends MovingObject {
  Biker({
    required super.offset,
    required super.z,
    required super.maxSpeed,
    super.percent,
  });
}
