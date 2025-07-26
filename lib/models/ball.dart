import 'package:flutter/material.dart';

class Ball {
  final String id;
  Offset currentPosition;
  final Offset originalPosition;
  final Color color;
  final double radius;
  bool isSelected;
  List<String> connectedBallIds;

  Ball({
    required this.id,
    required this.currentPosition,
    required this.originalPosition,
    required this.color,
    required this.radius,
    this.isSelected = false,
    List<String>? connectedBallIds,
  }) : connectedBallIds = connectedBallIds ?? [];

  /// Check if this ball is in its correct position
  bool get isInCorrectPosition {
    return (currentPosition - originalPosition).distance < 5.0;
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

  /// Create a copy of this ball with updated properties
  Ball copyWith({
    String? id,
    Offset? currentPosition,
    Offset? originalPosition,
    Color? color,
    double? radius,
    bool? isSelected,
    List<String>? connectedBallIds,
  }) {
    return Ball(
      id: id ?? this.id,
      currentPosition: currentPosition ?? this.currentPosition,
      originalPosition: originalPosition ?? this.originalPosition,
      color: color ?? this.color,
      radius: radius ?? this.radius,
      isSelected: isSelected ?? this.isSelected,
      connectedBallIds: connectedBallIds ?? List.from(this.connectedBallIds),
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
