import 'dart:math';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' hide Colors;

class GameHelpers {
  static final Random _random = Random();

  /// Generate a random position within the given bounds
  static Offset generateRandomPosition(Size bounds, double ballRadius) {
    final padding = ballRadius + 10;
    return Offset(
      padding + _random.nextDouble() * (bounds.width - 2 * padding),
      padding + _random.nextDouble() * (bounds.height - 2 * padding),
    );
  }

  /// Check if two positions are too close to each other
  static bool positionsTooClose(Offset pos1, Offset pos2, double minDistance) {
    return (pos1 - pos2).distance < minDistance;
  }

  /// Generate a unique ball ID
  static String generateBallId() {
    return 'ball_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(10000)}';
  }

  /// Calculate distance between two points
  static double calculateDistance(Offset point1, Offset point2) {
    return (point1 - point2).distance;
  }

  /// Check if a point is within a circle
  static bool isPointInCircle(
    Offset point,
    Offset circleCenter,
    double radius,
  ) {
    return calculateDistance(point, circleCenter) <= radius;
  }

  /// Generate a random color for balls
  static Color generateRandomBallColor() {
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.orange,
      Colors.pink,
      Colors.teal,
      Colors.indigo,
      Colors.cyan,
    ];
    return colors[_random.nextInt(colors.length)];
  }

  /// Fisher-Yates shuffle algorithm for positions
  static List<Offset> shufflePositions(List<Offset> positions) {
    final shuffled = List<Offset>.from(positions);
    for (int i = shuffled.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final temp = shuffled[i];
      shuffled[i] = shuffled[j];
      shuffled[j] = temp;
    }
    return shuffled;
  }

  /// Ensure minimum distance between all positions
  static List<Offset> ensureMinimumDistance(
    List<Offset> positions,
    double minDistance,
  ) {
    final result = <Offset>[];

    for (final position in positions) {
      bool tooClose = false;
      for (final existingPosition in result) {
        if (positionsTooClose(position, existingPosition, minDistance)) {
          tooClose = true;
          break;
        }
      }
      if (!tooClose) {
        result.add(position);
      }
    }

    return result;
  }

  /// Calculate the center point of multiple positions
  static Offset calculateCenter(List<Offset> positions) {
    if (positions.isEmpty) return Offset.zero;

    double sumX = 0;
    double sumY = 0;

    for (final position in positions) {
      sumX += position.dx;
      sumY += position.dy;
    }

    return Offset(sumX / positions.length, sumY / positions.length);
  }
}
