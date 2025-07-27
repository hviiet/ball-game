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
  final TickerProvider _vsync;
  final Set<AnimationController> _disposedControllers = {};
  bool _disposed = false;

  GameViewModel(this._vsync)
    : _gameState = GameState(balls: [], connections: []);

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

    // Set all connections as correct during setup phase
    _setAllConnectionsAsCorrect();

    notifyListeners();

    Timer(GameConstants.setupPhaseDuration, () {
      _startShufflePhase();
    });
  }

  /// Set all connections as correct (for setup phase)
  void _setAllConnectionsAsCorrect() {
    for (int i = 0; i < _gameState.connections.length; i++) {
      _gameState.connections[i] = _gameState.connections[i].copyWith(
        state: conn.ConnectionState.correct,
      );
    }
    _gameState = _gameState.copyWith(
      correctConnections: _gameState.connections.length,
    );
  }

  /// Start the shuffle phase
  void _startShufflePhase() {
    _gameState = _gameState.copyWith(currentPhase: GamePhase.shuffle);
    notifyListeners();

    // Shuffle ball positions
    final shuffledPositions = GameLogic.shuffleBallPositions(_gameState.balls);
    GameLogic.applyShuffledPositions(_gameState.balls, shuffledPositions);

    // Update connection states immediately after shuffling
    _updateConnectionStates();

    Timer(GameConstants.shuffleAnimationDuration, () {
      _startPlayingPhase();
    });
  }

  /// Start the playing phase
  void _startPlayingPhase() {
    if (_disposed) return;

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
          !_gameState.isPaused &&
          !_disposed) {
        notifyListeners();
      }
    });
  }

  /// Handle ball tap
  void onBallTapped(String ballId) {
    if (_disposed ||
        _gameState.currentPhase != GamePhase.playing ||
        _gameState.isPaused) {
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

  /// Swap selected balls with animation
  void _swapSelectedBalls() async {
    final selected = _gameState.selectedBalls;
    if (selected.length != 2) return;

    final ball1 = selected[0];
    final ball2 = selected[1];

    // Find ball indices
    final index1 = _gameState.balls.indexWhere((b) => b.id == ball1.id);
    final index2 = _gameState.balls.indexWhere((b) => b.id == ball2.id);

    if (index1 != -1 && index2 != -1) {
      // Set up animation controllers
      final controller1 = AnimationController(
        duration: GameConstants.swapAnimationDuration,
        vsync: _vsync,
      );

      final controller2 = AnimationController(
        duration: GameConstants.swapAnimationDuration,
        vsync: _vsync,
      );

      // Update balls with animation state
      _gameState.balls[index1] = _gameState.balls[index1].copyWith(
        targetPosition: ball2.currentPosition,
        isAnimating: true,
        animationController: controller1,
        isSelected: false,
      );

      _gameState.balls[index2] = _gameState.balls[index2].copyWith(
        targetPosition: ball1.currentPosition,
        isAnimating: true,
        animationController: controller2,
        isSelected: false,
      );

      // Start animations
      controller1.forward();
      controller2.forward();

      // Listen to animation updates
      controller1.addListener(() {
        if (!_disposed) {
          notifyListeners();
        }
      });

      controller2.addListener(() {
        if (!_disposed) {
          notifyListeners();
        }
      });

      // Complete the swap when animations finish
      controller1.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _completeSwap(index1, controller1);
        }
      });

      controller2.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _completeSwap(index2, controller2);
        }
      });

      _gameState = _gameState.copyWith(moveCount: _gameState.moveCount + 1);
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  /// Complete the swap after animation
  void _completeSwap(int ballIndex, AnimationController controller) {
    if (_disposed) return;

    final ball = _gameState.balls[ballIndex];
    if (ball.targetPosition != null) {
      _gameState.balls[ballIndex] = ball.copyWith(
        currentPosition: ball.targetPosition!,
        targetPosition: null,
        isAnimating: false,
        animationController: null,
      );
    }

    // Dispose controller only if not already disposed
    if (!_disposedControllers.contains(controller)) {
      controller.dispose();
      _disposedControllers.add(controller);
    }

    // Update connection states after both animations complete
    if (!_gameState.balls.any((b) => b.isAnimating)) {
      _updateConnectionStates();

      // Check for victory
      if (_gameState.isWon) {
        _onGameWon();
      }
    }
  }

  /// Update connection states
  void _updateConnectionStates() {
    _gameState.updateConnectionStates();
  }

  /// Handle game won
  void _onGameWon() {
    if (_disposed) return;

    _gameState = _gameState.copyWith(currentPhase: GamePhase.victory);
    _gameTimer?.cancel();
    notifyListeners();
  }

  /// Pause the game
  void pauseGame() {
    if (_disposed || _gameState.currentPhase != GamePhase.playing) {
      return;
    }

    _gameState = _gameState.copyWith(isPaused: true);
    notifyListeners();
  }

  /// Resume the game
  void resumeGame() {
    if (_disposed || _gameState.currentPhase != GamePhase.playing) {
      return;
    }

    _gameState = _gameState.copyWith(isPaused: false);
    notifyListeners();
  }

  /// Restart the game
  void restartGame() {
    if (_disposed) return;

    _gameTimer?.cancel();

    // Dispose any active animation controllers
    for (final ball in _gameState.balls) {
      if (ball.animationController != null &&
          !_disposedControllers.contains(ball.animationController)) {
        ball.animationController!.dispose();
        _disposedControllers.add(ball.animationController!);
      }
    }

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
    _disposed = true;
    _gameTimer?.cancel();

    // Dispose animation controllers
    for (final ball in _gameState.balls) {
      if (ball.animationController != null &&
          !_disposedControllers.contains(ball.animationController)) {
        ball.animationController!.dispose();
        _disposedControllers.add(ball.animationController!);
      }
    }

    super.dispose();
  }
}
