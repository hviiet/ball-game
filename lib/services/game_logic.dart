import 'dart:math';
import 'package:flutter/material.dart';
import '../models/ball.dart';
import '../models/connection.dart';
import '../models/game_state.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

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

    // Generate balls with positions
    final balls = _generateBalls(ballCount, boardSize);

    // Generate connections between balls
    final connections = _generateConnections(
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

  /// Generate balls with random positions
  static List<Ball> _generateBalls(int count, Size boardSize) {
    final balls = <Ball>[];
    final minDistance = GameConstants.ballRadius * 2.5;

    for (int i = 0; i < count; i++) {
      Offset position;
      int attempts = 0;
      const maxAttempts = 100;

      do {
        position = GameHelpers.generateRandomPosition(
          boardSize,
          GameConstants.ballRadius,
        );
        attempts++;
      } while (_isPositionTooClose(position, balls, minDistance) &&
          attempts < maxAttempts);

      final ball = Ball(
        id: GameHelpers.generateBallId(),
        currentPosition: position,
        originalPosition: position,
        color: GameHelpers.generateRandomBallColor(),
        radius: GameConstants.ballRadius,
      );

      balls.add(ball);
    }

    return balls;
  }

  /// Check if a position is too close to existing balls
  static bool _isPositionTooClose(
    Offset position,
    List<Ball> existingBalls,
    double minDistance,
  ) {
    for (final ball in existingBalls) {
      if (GameHelpers.calculateDistance(position, ball.currentPosition) <
          minDistance) {
        return true;
      }
    }
    return false;
  }

  /// Generate connections between balls using graph theory
  static List<Connection> _generateConnections(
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
        _addRandomConnections(ball, ballMap, neededConnections, connections);
      }
    }

    // Then add additional random connections up to maxConnections
    for (final ball in balls) {
      final currentConnections = ball.connectionCount;
      final maxAdditional = maxConnections - currentConnections;

      if (maxAdditional > 0) {
        final additionalCount = _random.nextInt(maxAdditional + 1);
        _addRandomConnections(ball, ballMap, additionalCount, connections);
      }
    }

    return connections;
  }

  /// Add random connections to a ball
  static void _addRandomConnections(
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

    final connectionsToAdd = min(count, availableBalls.length);

    for (int i = 0; i < connectionsToAdd; i++) {
      if (availableBalls.isEmpty) break;

      final randomIndex = _random.nextInt(availableBalls.length);
      final otherBall = availableBalls.removeAt(randomIndex);

      // Create bidirectional connection
      final connection = Connection(
        fromBallId: ball.id,
        toBallId: otherBall.id,
      );

      connections.add(connection);

      // Update ball connection lists
      ball.addConnection(otherBall.id);
      otherBall.addConnection(ball.id);
    }
  }

  /// Shuffle ball positions while preserving connections
  static List<Offset> shuffleBallPositions(List<Ball> balls) {
    final positions = balls.map((ball) => ball.currentPosition).toList();
    return GameHelpers.shufflePositions(positions);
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
