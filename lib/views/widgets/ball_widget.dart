import 'package:flutter/material.dart';
import '../../models/ball.dart';
import '../../utils/constants.dart';

class BallWidget extends StatelessWidget {
  final Ball ball;
  final VoidCallback? onTap;
  final bool isInCorrectPosition;
  final Size boardSize;
  final Size originalScreenSize;

  const BallWidget({
    super.key,
    required this.ball,
    this.onTap,
    this.isInCorrectPosition = false,
    required this.boardSize,
    required this.originalScreenSize,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate relative position within the game board
    final relativeX =
        (ball.currentPosition.dx / originalScreenSize.width) * boardSize.width;
    final relativeY =
        (ball.currentPosition.dy / originalScreenSize.height) *
        boardSize.height;

    // Ensure ball stays within board boundaries
    final clampedX = (relativeX - ball.radius).clamp(
      0.0,
      boardSize.width - ball.radius * 2,
    );
    final clampedY = (relativeY - ball.radius).clamp(
      0.0,
      boardSize.height - ball.radius * 2,
    );

    return Positioned(
      left: clampedX,
      top: clampedY,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: GameConstants.selectionAnimationDuration,
          width: ball.radius * 2,
          height: ball.radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _getBallColor(),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(child: _buildBallContent()),
        ),
      ),
    );
  }

  Color _getBallColor() {
    if (ball.isSelected) {
      return GameConstants.selectedBallColor;
    }

    if (isInCorrectPosition) {
      return Colors.green.withOpacity(0.8);
    }

    return ball.color;
  }

  Widget _buildBallContent() {
    // Show a small indicator for correct position
    if (isInCorrectPosition) {
      return Icon(Icons.check, color: Colors.white, size: ball.radius * 0.6);
    }

    // Show selection indicator
    if (ball.isSelected) {
      return Icon(Icons.circle, color: Colors.white, size: ball.radius * 0.8);
    }

    // Default ball appearance
    return Container(
      width: ball.radius * 0.6,
      height: ball.radius * 0.6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.3),
        border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
      ),
    );
  }
}
