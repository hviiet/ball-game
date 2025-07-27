import 'ball.dart';
import 'connection.dart' as conn;

enum GamePhase { setup, shuffle, playing, victory }

class GameState {
  List<Ball> balls;
  List<conn.Connection> connections;
  GamePhase currentPhase;
  int moveCount;
  int correctConnections;
  DateTime? startTime;
  String difficulty;
  bool isPaused;

  GameState({
    required this.balls,
    required this.connections,
    this.currentPhase = GamePhase.setup,
    this.moveCount = 0,
    this.correctConnections = 0,
    this.startTime,
    this.difficulty = 'medium',
    this.isPaused = false,
  });

  /// Get the total number of connections
  int get totalConnections => connections.length;

  /// Get the percentage of correct connections
  double get correctConnectionPercentage {
    if (totalConnections == 0) return 0.0;
    return (correctConnections / totalConnections) * 100;
  }

  /// Check if the game is won
  bool get isWon =>
      correctConnections == totalConnections && totalConnections > 0;

  /// Get the elapsed time since game start
  Duration? get elapsedTime {
    if (startTime == null) return null;
    return DateTime.now().difference(startTime!);
  }

  /// Get the formatted elapsed time string
  String get formattedElapsedTime {
    final elapsed = elapsedTime;
    if (elapsed == null) return '00:00';

    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Get selected balls
  List<Ball> get selectedBalls {
    return balls.where((ball) => ball.isSelected).toList();
  }

  /// Check if a ball can be selected
  bool canSelectBall(String ballId) {
    final selectedCount = selectedBalls.length;
    if (selectedCount >= 2) return false;

    final ball = balls.firstWhere((b) => b.id == ballId);
    return !ball.isSelected;
  }

  /// Select a ball
  void selectBall(String ballId) {
    if (!canSelectBall(ballId)) return;

    final ballIndex = balls.indexWhere((b) => b.id == ballId);
    if (ballIndex != -1) {
      balls[ballIndex] = balls[ballIndex].copyWith(isSelected: true);
    }
  }

  /// Deselect a ball
  void deselectBall(String ballId) {
    final ballIndex = balls.indexWhere((b) => b.id == ballId);
    if (ballIndex != -1) {
      balls[ballIndex] = balls[ballIndex].copyWith(isSelected: false);
    }
  }

  /// Deselect all balls
  void deselectAllBalls() {
    for (int i = 0; i < balls.length; i++) {
      balls[i] = balls[i].copyWith(isSelected: false);
    }
  }

  /// Swap positions of two selected balls
  void swapSelectedBalls() {
    final selected = selectedBalls;
    if (selected.length != 2) return;

    final ball1 = selected[0];
    final ball2 = selected[1];

    // Find ball indices
    final index1 = balls.indexWhere((b) => b.id == ball1.id);
    final index2 = balls.indexWhere((b) => b.id == ball2.id);

    if (index1 != -1 && index2 != -1) {
      // Swap positions
      final tempPosition = ball1.currentPosition;
      balls[index1] = balls[index1].copyWith(
        currentPosition: ball2.currentPosition,
        isSelected: false,
      );
      balls[index2] = balls[index2].copyWith(
        currentPosition: tempPosition,
        isSelected: false,
      );

      moveCount++;
    }
  }

  /// Update connection states based on current ball positions
  void updateConnectionStates() {
    correctConnections = 0;

    for (int i = 0; i < connections.length; i++) {
      final connection = connections[i];
      final ball1 = balls.firstWhere((b) => b.id == connection.fromBallId);
      final ball2 = balls.firstWhere((b) => b.id == connection.toBallId);

      // Check if the connection is correct by comparing current positions with original positions
      final isCorrect = _isConnectionCorrect(ball1, ball2);

      connections[i] = connection.copyWith(
        state: isCorrect
            ? conn.ConnectionState.correct
            : conn.ConnectionState.incorrect,
      );

      if (isCorrect) {
        correctConnections++;
      }
    }
  }

  /// Check if a connection is correct based on ball positions
  bool _isConnectionCorrect(Ball ball1, Ball ball2) {
    // Check if both balls are close to their original positions
    final ball1Distance =
        (ball1.currentPosition - ball1.originalPosition).distance;
    final ball2Distance =
        (ball2.currentPosition - ball2.originalPosition).distance;

    // Use a tolerance of 15 pixels for "correct" position (increased for better detection)
    const tolerance = 15.0;
    return ball1Distance < tolerance && ball2Distance < tolerance;
  }

  /// Create a copy of this game state with updated properties
  GameState copyWith({
    List<Ball>? balls,
    List<conn.Connection>? connections,
    GamePhase? currentPhase,
    int? moveCount,
    int? correctConnections,
    DateTime? startTime,
    String? difficulty,
    bool? isPaused,
  }) {
    return GameState(
      balls: balls ?? List.from(this.balls),
      connections: connections ?? List.from(this.connections),
      currentPhase: currentPhase ?? this.currentPhase,
      moveCount: moveCount ?? this.moveCount,
      correctConnections: correctConnections ?? this.correctConnections,
      startTime: startTime ?? this.startTime,
      difficulty: difficulty ?? this.difficulty,
      isPaused: isPaused ?? this.isPaused,
    );
  }

  @override
  String toString() {
    return 'GameState(phase: $currentPhase, moves: $moveCount, correct: $correctConnections/$totalConnections)';
  }
}
