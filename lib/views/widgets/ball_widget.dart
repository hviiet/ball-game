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
    // Use animated position if available, otherwise use current position
    final position = ball.isAnimating
        ? ball.animatedPosition
        : ball.currentPosition;

    // Calculate relative position within the game board
    final relativeX =
        (position.dx / originalScreenSize.width) * boardSize.width;
    final relativeY =
        (position.dy / originalScreenSize.height) * boardSize.height;

    // Ensure ball stays within board boundaries
    final clampedX = (relativeX - ball.radius).clamp(
      0.0,
      boardSize.width - ball.radius * 2,
    );
    final clampedY = (relativeY - ball.radius).clamp(
      0.0,
      boardSize.height - ball.radius * 2,
    );

    // Calculate scale animation during swap
    double scale = 1.0;
    if (ball.isAnimating && ball.animationController != null) {
      final t = ball.animationController!.value;
      // Scale up slightly during the middle of the animation
      scale = 1.0 + 0.2 * (1 - (2 * t - 1).abs());
    } else if (ball.isSelected) {
      scale = GameConstants.selectedBallScale;
    }

    return Positioned(
      left: clampedX,
      top: clampedY,
      child: GestureDetector(
        onTap: onTap,
        child: Transform.scale(
          scale: scale,
          child: AnimatedContainer(
            duration: ball.isAnimating
                ? GameConstants.swapAnimationDuration
                : GameConstants.selectionAnimationDuration,
            curve: ball.isAnimating ? Curves.easeInOut : Curves.easeInOut,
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
