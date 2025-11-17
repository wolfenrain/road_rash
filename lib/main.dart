import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:road_rash/game.dart';

void main() {
  runApp(GameWidget.controlled(gameFactory: RoadRashGame.new));
}
