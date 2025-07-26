import 'dart:async';
import 'package:flutter/material.dart';
import '../models/game_state.dart';
import '../models/ball.dart';
import '../models/connection.dart' as conn;
import '../services/game_logic.dart';
import '../utils/constants.dart';

class GameViewModel extends ChangeNotifier {
  GameState _gameState;
  Timer? _gameTimer;
  Size _boardSize = Size.zero;
  bool _isInitialized = false;

  GameViewModel() : _gameState = GameState(balls: [], connections: []);

  // Getters
  GameState get gameState => _gameState;
  bool get isInitialized => _isInitialized;
  bool get isWon => _gameState.isWon;
  bool get isPaused => _gameState.isPaused;
  GamePhase get currentPhase => _gameState.currentPhase;
  int get moveCount => _gameState.moveCount;
  int get correctConnections => _gameState.correctConnections;
  int get totalConnections => _gameState.totalConnections;
  double get correctConnectionPercentage =>
      _gameState.correctConnectionPercentage;
  String get formattedElapsedTime => _gameState.formattedElapsedTime;
  List<Ball> get balls => _gameState.balls;
  List<Ball> get selectedBalls => _gameState.selectedBalls;

  /// Initialize the game with board size and difficulty
  void initializeGame(Size boardSize, String difficulty) {
    _boardSize = boardSize;
    _gameState = GameLogic.generateGame(difficulty, boardSize);
    _isInitialized = true;
    notifyListeners();
  }

  /// Start the game phases
  void startGame() {
    _startSetupPhase();
  }

  /// Start the setup phase (show correct configuration)
  void _startSetupPhase() {
    _gameState = _gameState.copyWith(currentPhase: GamePhase.setup);
    notifyListeners();

    Timer(GameConstants.setupPhaseDuration, () {
      _startShufflePhase();
    });
  }

  /// Start the shuffle phase
  void _startShufflePhase() {
    _gameState = _gameState.copyWith(currentPhase: GamePhase.shuffle);
    notifyListeners();

    // Shuffle ball positions
    final shuffledPositions = GameLogic.shuffleBallPositions(_gameState.balls);
    GameLogic.applyShuffledPositions(_gameState.balls, shuffledPositions);

    Timer(GameConstants.shuffleAnimationDuration, () {
      _startPlayingPhase();
    });
  }

  /// Start the playing phase
  void _startPlayingPhase() {
    _gameState = _gameState.copyWith(
      currentPhase: GamePhase.playing,
      startTime: DateTime.now(),
    );
    _startGameTimer();
    _updateConnectionStates();
    notifyListeners();
  }

  /// Start the game timer
  void _startGameTimer() {
    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_gameState.currentPhase == GamePhase.playing &&
          !_gameState.isPaused) {
        notifyListeners();
      }
    });
  }

  /// Handle ball tap
  void onBallTapped(String ballId) {
    if (_gameState.currentPhase != GamePhase.playing || _gameState.isPaused) {
      return;
    }

    final ball = _gameState.balls.firstWhere((b) => b.id == ballId);

    if (ball.isSelected) {
      _gameState.deselectBall(ballId);
    } else if (_gameState.canSelectBall(ballId)) {
      _gameState.selectBall(ballId);

      // If two balls are selected, swap them
      if (_gameState.selectedBalls.length == 2) {
        _swapSelectedBalls();
      }
    }

    notifyListeners();
  }

  /// Swap selected balls
  void _swapSelectedBalls() {
    _gameState.swapSelectedBalls();
    _updateConnectionStates();

    // Check for victory
    if (_gameState.isWon) {
      _onGameWon();
    }
  }

  /// Update connection states
  void _updateConnectionStates() {
    _gameState.updateConnectionStates();
  }

  /// Handle game won
  void _onGameWon() {
    _gameState = _gameState.copyWith(currentPhase: GamePhase.victory);
    _gameTimer?.cancel();
    notifyListeners();
  }

  /// Pause the game
  void pauseGame() {
    if (_gameState.currentPhase == GamePhase.playing) {
      _gameState = _gameState.copyWith(isPaused: true);
      notifyListeners();
    }
  }

  /// Resume the game
  void resumeGame() {
    if (_gameState.currentPhase == GamePhase.playing) {
      _gameState = _gameState.copyWith(isPaused: false);
      notifyListeners();
    }
  }

  /// Restart the game
  void restartGame() {
    _gameTimer?.cancel();
    final difficulty = _gameState.difficulty;
    _gameState = GameLogic.generateGame(difficulty, _boardSize);
    _isInitialized = true;
    notifyListeners();

    // Start the game phases again
    startGame();
  }

  /// Get a hint
  List<Ball> getHint() {
    if (_gameState.currentPhase != GamePhase.playing) return [];
    return GameLogic.getHint(_gameState);
  }

  /// Calculate final score
  int getFinalScore() {
    return GameLogic.calculateScore(_gameState);
  }

  /// Check if a ball is in correct position
  bool isBallInCorrectPosition(String ballId) {
    final ball = _gameState.balls.firstWhere((b) => b.id == ballId);
    return ball.isInCorrectPosition;
  }

  /// Get connection state for a connection
  conn.ConnectionState? getConnectionState(String fromBallId, String toBallId) {
    for (final connection in _gameState.connections) {
      if ((connection.fromBallId == fromBallId &&
              connection.toBallId == toBallId) ||
          (connection.fromBallId == toBallId &&
              connection.toBallId == fromBallId)) {
        return connection.state;
      }
    }
    return null;
  }

  /// Get all connections for a ball
  List<conn.Connection> getConnectionsForBall(String ballId) {
    return _gameState.connections
        .where((connection) => connection.involvesBall(ballId))
        .toList();
  }

  /// Dispose resources
  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }
}
