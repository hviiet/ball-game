import 'package:flutter/material.dart';

enum ConnectionState { correct, incorrect, neutral }

class Connection {
  final String fromBallId;
  final String toBallId;
  ConnectionState state;

  Connection({
    required this.fromBallId,
    required this.toBallId,
    this.state = ConnectionState.neutral,
  });

  /// Get the color for this connection based on its state
  Color get color {
    switch (state) {
      case ConnectionState.correct:
        return Colors.green;
      case ConnectionState.incorrect:
        return Colors.red;
      case ConnectionState.neutral:
        return Colors.grey;
    }
  }

  /// Check if this connection is between the same balls as another connection
  bool isSameConnection(Connection other) {
    return (fromBallId == other.fromBallId && toBallId == other.toBallId) ||
        (fromBallId == other.toBallId && toBallId == other.fromBallId);
  }

  /// Get the other ball ID in this connection
  String getOtherBallId(String ballId) {
    if (fromBallId == ballId) return toBallId;
    if (toBallId == ballId) return fromBallId;
    throw ArgumentError('Ball ID $ballId is not part of this connection');
  }

  /// Check if this connection involves the given ball
  bool involvesBall(String ballId) {
    return fromBallId == ballId || toBallId == ballId;
  }

  /// Create a copy of this connection with updated properties
  Connection copyWith({
    String? fromBallId,
    String? toBallId,
    ConnectionState? state,
  }) {
    return Connection(
      fromBallId: fromBallId ?? this.fromBallId,
      toBallId: toBallId ?? this.toBallId,
      state: state ?? this.state,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Connection && isSameConnection(other);
  }

  @override
  int get hashCode => fromBallId.hashCode ^ toBallId.hashCode;

  @override
  String toString() {
    return 'Connection($fromBallId -> $toBallId, state: $state)';
  }
}
