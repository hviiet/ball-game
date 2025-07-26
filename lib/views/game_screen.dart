import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/game_viewmodel.dart';
import '../models/game_state.dart';
import '../utils/constants.dart';
import 'widgets/game_board.dart';

class GameScreen extends StatefulWidget {
  final String difficulty;

  const GameScreen({super.key, required this.difficulty});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  Size? _screenSize;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final screenSize = MediaQuery.of(context).size;
      setState(() {
        _screenSize = screenSize;
      });

      final viewModel = context.read<GameViewModel>();
      viewModel.initializeGame(screenSize, widget.difficulty);
      viewModel.startGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],
      appBar: AppBar(
        title: const Text('Ball Connection Puzzle'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Consumer<GameViewModel>(
            builder: (context, viewModel, child) {
              return PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'restart':
                      viewModel.restartGame();
                      break;
                    case 'hint':
                      _showHint(viewModel);
                      break;
                    case 'pause':
                      if (viewModel.isPaused) {
                        viewModel.resumeGame();
                      } else {
                        viewModel.pauseGame();
                      }
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'restart',
                    child: Row(
                      children: [
                        Icon(Icons.refresh),
                        SizedBox(width: 8),
                        Text('Restart'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'hint',
                    child: Row(
                      children: [
                        Icon(Icons.lightbulb),
                        SizedBox(width: 8),
                        Text('Hint'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'pause',
                    child: Row(
                      children: [
                        Icon(
                          viewModel.isPaused ? Icons.play_arrow : Icons.pause,
                        ),
                        const SizedBox(width: 8),
                        Text(viewModel.isPaused ? 'Resume' : 'Pause'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer<GameViewModel>(
        builder: (context, viewModel, child) {
          if (!viewModel.isInitialized || _screenSize == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              // Game stats
              _buildGameStats(viewModel),

              // Game board
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(GameConstants.gameBoardPadding),
                  child: GameBoard(
                    balls: viewModel.balls,
                    connections: viewModel.gameState.connections,
                    onBallTapped: viewModel.onBallTapped,
                    showConnectionStates:
                        viewModel.currentPhase == GamePhase.playing,
                    currentPhase: viewModel.currentPhase,
                    originalScreenSize: _screenSize!,
                  ),
                ),
              ),

              // Game controls
              _buildGameControls(viewModel),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGameStats(GameViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(GameConstants.gameBoardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            'Moves',
            viewModel.moveCount.toString(),
            Icons.swap_horiz,
            Colors.blue,
          ),
          _buildStatItem(
            'Time',
            viewModel.formattedElapsedTime,
            Icons.timer,
            Colors.green,
          ),
          _buildStatItem(
            'Progress',
            '${viewModel.correctConnectionPercentage.round()}%',
            Icons.check_circle,
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildGameControls(GameViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(GameConstants.gameBoardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ElevatedButton.icon(
            onPressed: viewModel.currentPhase == GamePhase.playing
                ? () => _showHint(viewModel)
                : null,
            icon: const Icon(Icons.lightbulb),
            label: const Text('Hint'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => viewModel.restartGame(),
            icon: const Icon(Icons.refresh),
            label: const Text('Restart'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showHint(GameViewModel viewModel) {
    final hintBalls = viewModel.getHint();
    if (hintBalls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hints available!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hint'),
        content: Text(
          'Try swapping these ${hintBalls.length} ball${hintBalls.length > 1 ? 's' : ''} to get closer to the solution!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
