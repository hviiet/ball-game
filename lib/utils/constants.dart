import 'package:flutter/material.dart';

class GameConstants {
  // Game Configuration
  static const int minBalls = 20;
  static const int maxBalls = 50;
  static const int minConnectionsPerBall = 2;
  static const int maxConnectionsPerBall = 8;

  // Animation Durations
  static const Duration setupPhaseDuration = Duration(seconds: 3);
  static const Duration shuffleAnimationDuration = Duration(milliseconds: 1500);
  static const Duration swapAnimationDuration = Duration(milliseconds: 300);
  static const Duration selectionAnimationDuration = Duration(
    milliseconds: 200,
  );

  // Visual Constants
  static const double ballRadius = 25.0;
  static const double connectionLineWidth = 3.0;
  static const double selectedBallScale = 1.2;

  // Colors
  static const Color correctConnectionColor = Colors.green;
  static const Color incorrectConnectionColor = Colors.red;
  static const Color neutralConnectionColor = Colors.grey;
  static const Color selectedBallColor = Colors.blue;
  static const Color defaultBallColor = Colors.blueGrey;

  // UI Constants
  static const double minTouchTarget = 44.0;
  static const double gameBoardPadding = 20.0;

  // Difficulty Levels
  static const Map<String, Map<String, int>> difficultyLevels = {
    'easy': {
      'minBalls': 10,
      'maxBalls': 15,
      'minConnections': 2,
      'maxConnections': 6,
    },
    'medium': {
      'minBalls': 20,
      'maxBalls': 30,
      'minConnections': 3,
      'maxConnections': 8,
    },
    'hard': {
      'minBalls': 40,
      'maxBalls': 50,
      'minConnections': 4,
      'maxConnections': 10,
    },
  };
}
