import 'package:flutter/material.dart';
import '../../models/ball.dart';
import '../../models/connection.dart' as conn;
import '../../models/game_state.dart';
import 'ball_widget.dart';
import 'connection_painter.dart';

class GameBoard extends StatelessWidget {
  final List<Ball> balls;
  final List<conn.Connection> connections;
  final Function(String) onBallTapped;
  final bool showConnectionStates;
  final GamePhase currentPhase;
  final Size originalScreenSize;

  const GameBoard({
    super.key,
    required this.balls,
    required this.connections,
    required this.onBallTapped,
    this.showConnectionStates = true,
    required this.currentPhase,
    required this.originalScreenSize,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = Size(constraints.maxWidth, constraints.maxHeight);

        return Container(
          width: boardSize.width,
          height: boardSize.height,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Draw connections
              CustomPaint(
                size: boardSize,
                painter: ConnectionPainter(
                  connections: connections,
                  ballMap: _createBallMap(),
                  showConnectionStates: _shouldShowConnectionStates(),
                  boardSize: boardSize,
                  originalScreenSize: originalScreenSize,
                ),
              ),

              // Draw balls with animation support
              ...balls.map((ball) => _buildAnimatedBall(ball, boardSize)),

              // Phase indicator overlay
              if (currentPhase != GamePhase.playing) _buildPhaseOverlay(),
            ],
          ),
        );
      },
    );
  }

  bool _shouldShowConnectionStates() {
    // Show connection states during setup (to show correct configuration)
    // and during playing phase (to show current state)
    // Also show during shuffle phase to display the preserved connection
    return currentPhase == GamePhase.setup ||
        currentPhase == GamePhase.playing ||
        currentPhase == GamePhase.shuffle;
  }

  Widget _buildAnimatedBall(Ball ball, Size boardSize) {
    if (ball.isAnimating && ball.animationController != null) {
      return AnimatedBuilder(
        animation: ball.animationController!,
        builder: (context, child) {
          return BallWidget(
            ball: ball,
            onTap: () => onBallTapped(ball.id),
            isInCorrectPosition: ball.isInCorrectPosition,
            boardSize: boardSize,
            originalScreenSize: originalScreenSize,
          );
        },
      );
    } else {
      return BallWidget(
        ball: ball,
        onTap: () => onBallTapped(ball.id),
        isInCorrectPosition: ball.isInCorrectPosition,
        boardSize: boardSize,
        originalScreenSize: originalScreenSize,
      );
    }
  }

  Map<String, Ball> _createBallMap() {
    final ballMap = <String, Ball>{};
    for (final ball in balls) {
      ballMap[ball.id] = ball;
    }
    return ballMap;
  }

  Widget _buildPhaseOverlay() {
    String message;
    Color backgroundColor;

    switch (currentPhase) {
      case GamePhase.setup:
        message = 'Memorize the correct positions...';
        backgroundColor = Colors.blue.withOpacity(0.8);
        break;
      case GamePhase.shuffle:
        message = 'Shuffling balls...';
        backgroundColor = Colors.orange.withOpacity(0.8);
        break;
      case GamePhase.victory:
        message = 'Congratulations! You won!';
        backgroundColor = Colors.green.withOpacity(0.8);
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
