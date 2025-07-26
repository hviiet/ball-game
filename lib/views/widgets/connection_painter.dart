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
    final paint = Paint()
      ..strokeWidth = GameConstants.connectionLineWidth
      ..strokeCap = StrokeCap.round;

    for (final connection in connections) {
      final fromBall = ballMap[connection.fromBallId];
      final toBall = ballMap[connection.toBallId];

      if (fromBall == null || toBall == null) continue;

      // Calculate relative positions within the game board
      final fromX =
          (fromBall.currentPosition.dx / originalScreenSize.width) *
          boardSize.width;
      final fromY =
          (fromBall.currentPosition.dy / originalScreenSize.height) *
          boardSize.height;
      final toX =
          (toBall.currentPosition.dx / originalScreenSize.width) *
          boardSize.width;
      final toY =
          (toBall.currentPosition.dy / originalScreenSize.height) *
          boardSize.height;

      // Determine line color based on connection state
      Color lineColor;
      if (showConnectionStates) {
        lineColor = connection.color;
      } else {
        lineColor = GameConstants.neutralConnectionColor;
      }

      paint.color = lineColor;

      // Draw the connection line
      canvas.drawLine(Offset(fromX, fromY), Offset(toX, toY), paint);
    }
  }

  @override
  bool shouldRepaint(ConnectionPainter oldDelegate) {
    return oldDelegate.connections != connections ||
        oldDelegate.ballMap != ballMap ||
        oldDelegate.showConnectionStates != showConnectionStates ||
        oldDelegate.boardSize != boardSize ||
        oldDelegate.originalScreenSize != originalScreenSize;
  }
}
