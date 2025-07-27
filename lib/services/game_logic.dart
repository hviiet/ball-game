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

/// Helper class for connection candidates
class _ConnectionCandidate {
  final Ball ball1;
  final Ball ball2;
  final double distance;

  _ConnectionCandidate({
    required this.ball1,
    required this.ball2,
    required this.distance,
  });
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

  /// Generate connections between balls without crossings - maximize connections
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

    // Then maximize connections using a greedy approach
    // Create all possible connections and sort them by distance
    final allPossibleConnections = <_ConnectionCandidate>[];

    for (int i = 0; i < balls.length; i++) {
      for (int j = i + 1; j < balls.length; j++) {
        final ball1 = balls[i];
        final ball2 = balls[j];

        // Skip if already connected or if either ball is at max connections
        if (ball1.isConnectedTo(ball2.id) ||
            ball1.connectionCount >= maxConnections ||
            ball2.connectionCount >= maxConnections) {
          continue;
        }

        final distance = GameHelpers.calculateDistance(
          ball1.currentPosition,
          ball2.currentPosition,
        );

        allPossibleConnections.add(
          _ConnectionCandidate(ball1: ball1, ball2: ball2, distance: distance),
        );
      }
    }

    // Sort by distance (closer connections first)
    allPossibleConnections.sort((a, b) => a.distance.compareTo(b.distance));

    // Add connections greedily, avoiding crossings
    for (final candidate in allPossibleConnections) {
      final connection = Connection(
        fromBallId: candidate.ball1.id,
        toBallId: candidate.ball2.id,
      );

      // Check if this connection would create crossings
      if (!_wouldCreateCrossing(connection, connections, ballMap)) {
        connections.add(connection);
        candidate.ball1.addConnection(candidate.ball2.id);
        candidate.ball2.addConnection(candidate.ball1.id);
      }
    }

    // Ensure all balls have at least one connection (fallback for isolated balls)
    _ensureAllBallsConnected(balls, connections, ballMap);

    return connections;
  }

  /// Ensure all balls have at least one connection (fallback for isolated balls)
  static void _ensureAllBallsConnected(
    List<Ball> balls,
    List<Connection> connections,
    Map<String, Ball> ballMap,
  ) {
    // Find balls with no connections
    final isolatedBalls = balls
        .where((ball) => ball.connectionCount == 0)
        .toList();

    if (isolatedBalls.isEmpty) return;

    // For each isolated ball, find the closest ball (with or without connections)
    for (final isolatedBall in isolatedBalls) {
      Ball? closestBall;
      double minDistance = double.maxFinite;

      for (final ball in balls) {
        if (ball.id == isolatedBall.id) continue;

        final distance = GameHelpers.calculateDistance(
          isolatedBall.currentPosition,
          ball.currentPosition,
        );

        if (distance < minDistance) {
          minDistance = distance;
          closestBall = ball;
        }
      }

      // Connect the isolated ball to the closest ball
      if (closestBall != null) {
        final connection = Connection(
          fromBallId: isolatedBall.id,
          toBallId: closestBall.id,
        );

        connections.add(connection);
        isolatedBall.addConnection(closestBall.id);
        closestBall.addConnection(isolatedBall.id);
      }
    }
  }

  /// Add non-crossing connections to a ball - maximize connections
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

    // Try to add as many non-crossing connections as possible
    for (int i = 0; i < connectionsToAdd; i++) {
      if (availableBalls.isEmpty) break;

      // Try to find a ball that doesn't create crossings
      Ball? selectedBall;
      int ballIndex = -1;

      // Try all available balls to find non-crossing connections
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

      // If no non-crossing connection found, skip this connection
      // We prioritize clean connections over quantity
      if (selectedBall == null) {
        continue;
      }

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

  /// Check if adding a connection would create crossings or pass through balls
  static bool _wouldCreateCrossing(
    Connection newConnection,
    List<Connection> existingConnections,
    Map<String, Ball> ballMap,
  ) {
    final fromBall = ballMap[newConnection.fromBallId];
    final toBall = ballMap[newConnection.toBallId];

    if (fromBall == null || toBall == null) return false;

    final newLine = _Line(fromBall.currentPosition, toBall.currentPosition);

    // Check if the line passes through any ball (except the endpoints)
    if (_linePassesThroughBall(
      newLine,
      ballMap,
      newConnection.fromBallId,
      newConnection.toBallId,
    )) {
      return true;
    }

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

  /// Check if a line passes through any ball (except the specified endpoints)
  static bool _linePassesThroughBall(
    _Line line,
    Map<String, Ball> ballMap,
    String excludeBallId1,
    String excludeBallId2,
  ) {
    for (final ball in ballMap.values) {
      // Skip the endpoint balls
      if (ball.id == excludeBallId1 || ball.id == excludeBallId2) {
        continue;
      }

      // Check if the ball's center is close to the line segment
      // Use a smaller tolerance to allow more connections
      if (_pointToLineDistance(line.start, line.end, ball.currentPosition) <
          GameConstants.ballRadius * 0.8) {
        return true;
      }
    }
    return false;
  }

  /// Calculate the distance from a point to a line segment
  static double _pointToLineDistance(
    Offset lineStart,
    Offset lineEnd,
    Offset point,
  ) {
    final A = point.dx - lineStart.dx;
    final B = point.dy - lineStart.dy;
    final C = lineEnd.dx - lineStart.dx;
    final D = lineEnd.dy - lineStart.dy;

    final dot = A * C + B * D;
    final lenSq = C * C + D * D;

    if (lenSq == 0) {
      // Line segment is actually a point
      return sqrt(
        (point.dx - lineStart.dx) * (point.dx - lineStart.dx) +
            (point.dy - lineStart.dy) * (point.dy - lineStart.dy),
      );
    }

    final param = dot / lenSq;

    double xx, yy;
    if (param < 0) {
      xx = lineStart.dx;
      yy = lineStart.dy;
    } else if (param > 1) {
      xx = lineEnd.dx;
      yy = lineEnd.dy;
    } else {
      xx = lineStart.dx + param * C;
      yy = lineStart.dy + param * D;
    }

    final dx = point.dx - xx;
    final dy = point.dy - yy;
    return sqrt(dx * dx + dy * dy);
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
    // Find a ball with connections and one of its connected balls
    Ball? ballToKeep = null;
    Ball? connectedBallToKeep = null;

    for (final ball in balls) {
      if (ball.connectedBallIds.isNotEmpty) {
        ballToKeep = ball;
        // Find one of its connected balls
        final connectedBallId = ball.connectedBallIds.first;
        connectedBallToKeep = balls.firstWhere((b) => b.id == connectedBallId);
        break;
      }
    }

    if (ballToKeep == null || connectedBallToKeep == null) {
      // No balls with connections found, do normal shuffle
      final positions = balls.map((ball) => ball.currentPosition).toList();
      return GameHelpers.shufflePositions(positions);
    }

    // Get the indices of the balls to keep in place
    final ballIndex = balls.indexOf(ballToKeep);
    final connectedBallIndex = balls.indexOf(connectedBallToKeep);

    if (ballIndex == -1 || connectedBallIndex == -1) {
      // Could not find ball indices, do normal shuffle
      final positions = balls.map((ball) => ball.currentPosition).toList();
      return GameHelpers.shufflePositions(positions);
    }

    // Shuffle all positions except the two we want to keep
    final positions = balls.map((ball) => ball.currentPosition).toList();
    final positionsToShuffle = <Offset>[];
    final indicesToShuffle = <int>[];

    for (int i = 0; i < positions.length; i++) {
      if (i != ballIndex && i != connectedBallIndex) {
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
