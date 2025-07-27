import 'package:flutter/material.dart';
import '../../models/ball.dart';
import '../../models/connection.dart' as conn;
import '../../utils/constants.dart';

class ConnectionPainter extends CustomPainter {
  final List<conn.Connection> connections;
  final Map<String, Ball> ballMap;
  final bool showConnectionStates;
  final Size boardSize;
  final Size originalScreenSize;

  ConnectionPainter({
    required this.connections,
    required this.ballMap,
    this.showConnectionStates = true,
    required this.boardSize,
    required this.originalScreenSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final connection in connections) {
      final fromBall = ballMap[connection.fromBallId];
      final toBall = ballMap[connection.toBallId];

      if (fromBall == null || toBall == null) continue;

      // Use animated positions if available, otherwise use current positions
      final fromPosition = fromBall.isAnimating
          ? fromBall.animatedPosition
          : fromBall.currentPosition;
      final toPosition = toBall.isAnimating
          ? toBall.animatedPosition
          : toBall.currentPosition;

      // Calculate relative positions within the game board
      final fromX =
          (fromPosition.dx / originalScreenSize.width) * boardSize.width;
      final fromY =
          (fromPosition.dy / originalScreenSize.height) * boardSize.height;
      final toX = (toPosition.dx / originalScreenSize.width) * boardSize.width;
      final toY =
          (toPosition.dy / originalScreenSize.height) * boardSize.height;

      // Determine line color based on connection state
      Color lineColor;
      if (showConnectionStates) {
        lineColor = connection.color;
      } else {
        lineColor = GameConstants.neutralConnectionColor;
      }

      // Draw glow effect (outer glow)
      final glowPaint = Paint()
        ..strokeWidth = GameConstants.connectionLineWidth + 4.0
        ..strokeCap = StrokeCap.round
        ..color = lineColor.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);

      canvas.drawLine(Offset(fromX, fromY), Offset(toX, toY), glowPaint);

      // Draw main line with opacity
      final mainPaint = Paint()
        ..strokeWidth = GameConstants.connectionLineWidth
        ..strokeCap = StrokeCap.round
        ..color = lineColor.withOpacity(0.8);

      canvas.drawLine(Offset(fromX, fromY), Offset(toX, toY), mainPaint);

      // Draw inner highlight for better definition
      final highlightPaint = Paint()
        ..strokeWidth = GameConstants.connectionLineWidth - 1.0
        ..strokeCap = StrokeCap.round
        ..color = lineColor.withOpacity(0.9);

      canvas.drawLine(Offset(fromX, fromY), Offset(toX, toY), highlightPaint);
    }
  }

  @override
  bool shouldRepaint(ConnectionPainter oldDelegate) {
    return oldDelegate.connections != connections ||
        oldDelegate.ballMap != ballMap ||
        oldDelegate.showConnectionStates != showConnectionStates ||
        oldDelegate.boardSize != boardSize ||
        oldDelegate.originalScreenSize != originalScreenSize ||
        _hasAnimatingBalls();
  }

  bool _hasAnimatingBalls() {
    return ballMap.values.any((ball) => ball.isAnimating);
  }
}
