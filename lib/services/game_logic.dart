import 'dart:math' show Random, sqrt, max, min;
import 'package:flutter/material.dart';
import '../models/ball.dart';
import '../models/connection.dart';
import '../models/game_state.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

/// Simple line segment class for intersection calculations
class _Line {
  final Offset start;
  final Offset end;

  _Line(this.start, this.end);
}

class GameLogic {
  static final Random _random = Random();

  /// Generate a new game with the specified difficulty
  static GameState generateGame(String difficulty, Size boardSize) {
    final config =
        GameConstants.difficultyLevels[difficulty] ??
        GameConstants.difficultyLevels['medium']!;

    final ballCount =
        _random.nextInt(config['maxBalls']! - config['minBalls']! + 1) +
        config['minBalls']!;

    final minConnections = config['minConnections']!;
    final maxConnections = config['maxConnections']!;

    // Generate balls with evenly spaced positions
    final balls = _generateEvenlySpacedBalls(ballCount, boardSize);

    // Generate connections between balls without crossings
    final connections = _generateNonCrossingConnections(
      balls,
      minConnections,
      maxConnections,
    );

    return GameState(
      balls: balls,
      connections: connections,
      difficulty: difficulty,
    );
  }

  /// Generate balls with evenly spaced positions using grid-based approach
  static List<Ball> _generateEvenlySpacedBalls(int count, Size boardSize) {
    final balls = <Ball>[];
    final ballRadius = GameConstants.ballRadius;
    final padding = ballRadius + 10;

    // Calculate optimal grid dimensions
    final cols = sqrt(count).ceil();
    final rows = (count / cols).ceil();

    // Calculate cell size to ensure even spacing
    final cellWidth = (boardSize.width - 2 * padding) / cols;
    final cellHeight = (boardSize.height - 2 * padding) / rows;

    // Ensure minimum spacing between balls
    final minSpacing = ballRadius * 3.0;
    final actualCellWidth = max(cellWidth, minSpacing);
    final actualCellHeight = max(cellHeight, minSpacing);

    // Adjust board usage to maintain aspect ratio
    final usedWidth = cols * actualCellWidth;
    final usedHeight = rows * actualCellHeight;
    final startX = (boardSize.width - usedWidth) / 2;
    final startY = (boardSize.height - usedHeight) / 2;

    for (int i = 0; i < count; i++) {
      final row = i ~/ cols;
      final col = i % cols;

      // Calculate base position in grid
      final baseX = startX + col * actualCellWidth + actualCellWidth / 2;
      final baseY = startY + row * actualCellHeight + actualCellHeight / 2;

      // Add small random offset to avoid perfect grid alignment
      final offsetX = (_random.nextDouble() - 0.5) * (actualCellWidth * 0.3);
      final offsetY = (_random.nextDouble() - 0.5) * (actualCellHeight * 0.3);

      final position = Offset(baseX + offsetX, baseY + offsetY);

      final ball = Ball(
        id: GameHelpers.generateBallId(),
        currentPosition: position,
        originalPosition: position,
        color: GameHelpers.generateRandomBallColor(),
        radius: ballRadius,
      );

      balls.add(ball);
    }

    return balls;
  }

  /// Generate connections between balls without crossings
  static List<Connection> _generateNonCrossingConnections(
    List<Ball> balls,
    int minConnections,
    int maxConnections,
  ) {
    final connections = <Connection>[];
    final ballMap = <String, Ball>{};

    // Create a map for quick ball lookup
    for (final ball in balls) {
      ballMap[ball.id] = ball;
    }

    // First, ensure all balls have at least minConnections
    for (final ball in balls) {
      final currentConnections = ball.connectionCount;
      final neededConnections = minConnections - currentConnections;

      if (neededConnections > 0) {
        _addNonCrossingConnections(
          ball,
          ballMap,
          neededConnections,
          connections,
        );
      }
    }

    // Then add additional random connections up to maxConnections
    for (final ball in balls) {
      final currentConnections = ball.connectionCount;
      final maxAdditional = maxConnections - currentConnections;

      if (maxAdditional > 0) {
        final additionalCount = _random.nextInt(maxAdditional + 1);
        _addNonCrossingConnections(ball, ballMap, additionalCount, connections);
      }
    }

    return connections;
  }

  /// Add non-crossing connections to a ball
  static void _addNonCrossingConnections(
    Ball ball,
    Map<String, Ball> ballMap,
    int count,
    List<Connection> connections,
  ) {
    final availableBalls = ballMap.values
        .where(
          (otherBall) =>
              otherBall.id != ball.id &&
              !ball.isConnectedTo(otherBall.id) &&
              otherBall.connectionCount < GameConstants.maxConnectionsPerBall,
        )
        .toList();

    // Sort available balls by distance to prefer closer connections
    availableBalls.sort((a, b) {
      final distA = GameHelpers.calculateDistance(
        ball.currentPosition,
        a.currentPosition,
      );
      final distB = GameHelpers.calculateDistance(
        ball.currentPosition,
        b.currentPosition,
      );
      return distA.compareTo(distB);
    });

    final connectionsToAdd = min(count, availableBalls.length);
    final addedConnections = <Connection>[];

    for (int i = 0; i < connectionsToAdd; i++) {
      if (availableBalls.isEmpty) break;

      // Try to find a ball that doesn't create crossings
      Ball? selectedBall;
      int ballIndex = -1;

      for (int j = 0; j < availableBalls.length; j++) {
        final candidateBall = availableBalls[j];
        final candidateConnection = Connection(
          fromBallId: ball.id,
          toBallId: candidateBall.id,
        );

        // Check if this connection would cross any existing connections
        if (!_wouldCreateCrossing(candidateConnection, connections, ballMap) &&
            !_wouldCreateCrossing(
              candidateConnection,
              addedConnections,
              ballMap,
            )) {
          selectedBall = candidateBall;
          ballIndex = j;
          break;
        }
      }

      // If no non-crossing connection found, just pick the closest one
      if (selectedBall == null && availableBalls.isNotEmpty) {
        selectedBall = availableBalls[0];
        ballIndex = 0;
      }

      if (selectedBall != null) {
        final connection = Connection(
          fromBallId: ball.id,
          toBallId: selectedBall.id,
        );

        connections.add(connection);
        addedConnections.add(connection);

        // Update ball connection lists
        ball.addConnection(selectedBall.id);
        selectedBall.addConnection(ball.id);

        // Remove the selected ball from available list
        availableBalls.removeAt(ballIndex);
      }
    }
  }

  /// Check if adding a connection would create crossings
  static bool _wouldCreateCrossing(
    Connection newConnection,
    List<Connection> existingConnections,
    Map<String, Ball> ballMap,
  ) {
    final fromBall = ballMap[newConnection.fromBallId];
    final toBall = ballMap[newConnection.toBallId];

    if (fromBall == null || toBall == null) return false;

    final newLine = _Line(fromBall.currentPosition, toBall.currentPosition);

    for (final existingConnection in existingConnections) {
      final existingFromBall = ballMap[existingConnection.fromBallId];
      final existingToBall = ballMap[existingConnection.toBallId];

      if (existingFromBall == null || existingToBall == null) continue;

      // Skip if the lines share an endpoint
      if (newConnection.fromBallId == existingConnection.fromBallId ||
          newConnection.fromBallId == existingConnection.toBallId ||
          newConnection.toBallId == existingConnection.fromBallId ||
          newConnection.toBallId == existingConnection.toBallId) {
        continue;
      }

      final existingLine = _Line(
        existingFromBall.currentPosition,
        existingToBall.currentPosition,
      );

      if (_linesIntersect(newLine, existingLine)) {
        return true;
      }
    }

    return false;
  }

  /// Check if two line segments intersect
  static bool _linesIntersect(_Line line1, _Line line2) {
    // Calculate the orientation of three points
    double orientation(Offset p, Offset q, Offset r) {
      return (q.dy - p.dy) * (r.dx - q.dx) - (q.dx - p.dx) * (r.dy - q.dy);
    }

    // Check if point q lies on segment pr
    bool onSegment(Offset p, Offset q, Offset r) {
      return q.dx <= max(p.dx, r.dx) &&
          q.dx >= min(p.dx, r.dx) &&
          q.dy <= max(p.dy, r.dy) &&
          q.dy >= min(p.dy, r.dy);
    }

    final p1 = line1.start;
    final q1 = line1.end;
    final p2 = line2.start;
    final q2 = line2.end;

    // Find the four orientations needed for general and special cases
    final o1 = orientation(p1, q1, p2);
    final o2 = orientation(p1, q1, q2);
    final o3 = orientation(p2, q2, p1);
    final o4 = orientation(p2, q2, q1);

    // General case
    if (o1 != 0 && o2 != 0 && o3 != 0 && o4 != 0) {
      return (o1 * o2 < 0) && (o3 * o4 < 0);
    }

    // Special cases for collinear points
    if (o1 == 0 && onSegment(p1, p2, q1)) return true;
    if (o2 == 0 && onSegment(p1, q2, q1)) return true;
    if (o3 == 0 && onSegment(p2, p1, q2)) return true;
    if (o4 == 0 && onSegment(p2, q1, q2)) return true;

    return false;
  }

  /// Shuffle ball positions while preserving connections and keeping at least one correct
  static List<Offset> shuffleBallPositions(List<Ball> balls) {
    // Simple approach: find a ball with connections and keep it in place
    Ball? ballToKeep = null;
    for (final ball in balls) {
      if (ball.connectedBallIds.isNotEmpty) {
        ballToKeep = ball;
        break;
      }
    }

    if (ballToKeep == null) {
      // No balls with connections found, do normal shuffle
      final positions = balls.map((ball) => ball.currentPosition).toList();
      return GameHelpers.shufflePositions(positions);
    }

    // Get the ball's index
    final ballIndex = balls.indexOf(ballToKeep);
    if (ballIndex == -1) {
      // Could not find ball index, do normal shuffle
      final positions = balls.map((ball) => ball.currentPosition).toList();
      return GameHelpers.shufflePositions(positions);
    }

    // Shuffle all positions except the one we want to keep
    final positions = balls.map((ball) => ball.currentPosition).toList();
    final positionsToShuffle = <Offset>[];
    final indicesToShuffle = <int>[];

    for (int i = 0; i < positions.length; i++) {
      if (i != ballIndex) {
        positionsToShuffle.add(positions[i]);
        indicesToShuffle.add(i);
      }
    }

    // Shuffle the other positions
    final shuffledOtherPositions = GameHelpers.shufflePositions(
      positionsToShuffle,
    );

    // Create the final result
    final result = List<Offset>.from(positions);
    for (int i = 0; i < indicesToShuffle.length; i++) {
      result[indicesToShuffle[i]] = shuffledOtherPositions[i];
    }

    return result;
  }

  /// Apply shuffled positions to balls
  static void applyShuffledPositions(
    List<Ball> balls,
    List<Offset> shuffledPositions,
  ) {
    for (int i = 0; i < balls.length && i < shuffledPositions.length; i++) {
      balls[i] = balls[i].copyWith(currentPosition: shuffledPositions[i]);
    }
  }

  /// Find ball at a given position
  static Ball? findBallAtPosition(List<Ball> balls, Offset position) {
    for (final ball in balls) {
      if (GameHelpers.isPointInCircle(
        position,
        ball.currentPosition,
        ball.radius,
      )) {
        return ball;
      }
    }
    return null;
  }

  /// Calculate score based on game completion
  static int calculateScore(GameState gameState) {
    if (!gameState.isWon) return 0;

    final baseScore = gameState.correctConnections * 100;
    final timeBonus = _calculateTimeBonus(gameState);
    final moveBonus = _calculateMoveBonus(gameState);

    return baseScore + timeBonus + moveBonus;
  }

  /// Calculate time bonus
  static int _calculateTimeBonus(GameState gameState) {
    final elapsed = gameState.elapsedTime;
    if (elapsed == null) return 0;

    // Bonus decreases with time (faster completion = higher bonus)
    final baseTimeBonus = 1000;
    final timePenalty = elapsed.inSeconds * 10;

    return max(0, baseTimeBonus - timePenalty);
  }

  /// Calculate move efficiency bonus
  static int _calculateMoveBonus(GameState gameState) {
    final totalConnections = gameState.totalConnections;
    final moveCount = gameState.moveCount;

    if (moveCount == 0) return 500;

    // Bonus for efficient solving (fewer moves = higher bonus)
    final efficiency = totalConnections / moveCount;
    return (efficiency * 100).round();
  }

  /// Check if the game is solvable
  static bool isGameSolvable(GameState gameState) {
    // A simple check: if all balls have at least one connection, it's likely solvable
    for (final ball in gameState.balls) {
      if (ball.connectionCount == 0) {
        return false;
      }
    }
    return true;
  }

  /// Get a hint for the player
  static List<Ball> getHint(GameState gameState) {
    final misplacedBalls = gameState.balls
        .where((ball) => !ball.isInCorrectPosition)
        .toList();

    if (misplacedBalls.isEmpty) return [];

    // Return up to 2 misplaced balls as a hint
    return misplacedBalls.take(2).toList();
  }
}
