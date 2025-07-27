import 'package:flutter/material.dart';

class Ball {
  final String id;
  Offset currentPosition;
  final Offset originalPosition;
  final Color color;
  final double radius;
  bool isSelected;
  List<String> connectedBallIds;

  // Animation properties
  Offset? targetPosition;
  bool isAnimating;
  AnimationController? animationController;

  Ball({
    required this.id,
    required this.currentPosition,
    required this.originalPosition,
    required this.color,
    required this.radius,
    this.isSelected = false,
    List<String>? connectedBallIds,
    this.targetPosition,
    this.isAnimating = false,
    this.animationController,
  }) : connectedBallIds = connectedBallIds ?? [];

  /// Check if this ball is in its correct position
  bool get isInCorrectPosition {
    return (currentPosition - originalPosition).distance < 15.0;
  }

  /// Get the number of connections this ball has
  int get connectionCount => connectedBallIds.length;

  /// Check if this ball is connected to another ball
  bool isConnectedTo(String ballId) {
    return connectedBallIds.contains(ballId);
  }

  /// Add a connection to another ball
  void addConnection(String ballId) {
    if (!connectedBallIds.contains(ballId)) {
      connectedBallIds.add(ballId);
    }
  }

  /// Remove a connection to another ball
  void removeConnection(String ballId) {
    connectedBallIds.remove(ballId);
  }

  /// Get the current animated position (for smooth transitions)
  Offset get animatedPosition {
    if (isAnimating && targetPosition != null && animationController != null) {
      final t = animationController!.value;

      // Create a curved path for more visual appeal
      final controlPoint = Offset(
        (currentPosition.dx + targetPosition!.dx) / 2,
        (currentPosition.dy + targetPosition!.dy) / 2 -
            50, // Offset upward for curve
      );

      // Quadratic Bezier curve interpolation
      final x =
          (1 - t) * (1 - t) * currentPosition.dx +
          2 * (1 - t) * t * controlPoint.dx +
          t * t * targetPosition!.dx;
      final y =
          (1 - t) * (1 - t) * currentPosition.dy +
          2 * (1 - t) * t * controlPoint.dy +
          t * t * targetPosition!.dy;

      return Offset(x, y);
    }
    return currentPosition;
  }

  /// Create a copy of this ball with updated properties
  Ball copyWith({
    String? id,
    Offset? currentPosition,
    Offset? originalPosition,
    Color? color,
    double? radius,
    bool? isSelected,
    List<String>? connectedBallIds,
    Offset? targetPosition,
    bool? isAnimating,
    AnimationController? animationController,
  }) {
    return Ball(
      id: id ?? this.id,
      currentPosition: currentPosition ?? this.currentPosition,
      originalPosition: originalPosition ?? this.originalPosition,
      color: color ?? this.color,
      radius: radius ?? this.radius,
      isSelected: isSelected ?? this.isSelected,
      connectedBallIds: connectedBallIds ?? List.from(this.connectedBallIds),
      targetPosition: targetPosition ?? this.targetPosition,
      isAnimating: isAnimating ?? this.isAnimating,
      animationController: animationController ?? this.animationController,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Ball && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Ball(id: $id, position: $currentPosition, connections: ${connectedBallIds.length})';
  }
}
