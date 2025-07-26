import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/constants.dart';
import '../viewmodels/game_viewmodel.dart';
import 'game_screen.dart';

class DifficultyScreen extends StatefulWidget {
  const DifficultyScreen({super.key});

  @override
  State<DifficultyScreen> createState() => _DifficultyScreenState();
}

class _DifficultyScreenState extends State<DifficultyScreen>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],
      appBar: AppBar(
        title: const Text('Select Difficulty'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Ball Connection Puzzle',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Restore the correct positions of interconnected balls by analyzing connection patterns and strategically swapping ball positions.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                ...GameConstants.difficultyLevels.entries.map((entry) {
                  final difficulty = entry.key;
                  final config = entry.value;
                  return _buildDifficultyCard(context, difficulty, config);
                }).toList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDifficultyCard(
    BuildContext context,
    String difficulty,
    Map<String, int> config,
  ) {
    final difficultyInfo = _getDifficultyInfo(difficulty);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          onTap: () => _startGame(context, difficulty),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: difficultyInfo.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(
                    difficultyInfo.icon,
                    color: difficultyInfo.color,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        difficultyInfo.title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: difficultyInfo.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${config['minBalls']}-${config['maxBalls']} balls, ${config['minConnections']}-${config['maxConnections']} connections each',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        difficultyInfo.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey[400],
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  DifficultyInfo _getDifficultyInfo(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return DifficultyInfo(
          title: 'Easy',
          description:
              'Perfect for beginners. Simple patterns with fewer connections.',
          color: Colors.green,
          icon: Icons.sentiment_satisfied,
        );
      case 'medium':
        return DifficultyInfo(
          title: 'Medium',
          description:
              'Balanced challenge. Moderate complexity with more connections.',
          color: Colors.orange,
          icon: Icons.sentiment_neutral,
        );
      case 'hard':
        return DifficultyInfo(
          title: 'Hard',
          description: 'Expert level. Complex patterns with many connections.',
          color: Colors.red,
          icon: Icons.sentiment_dissatisfied,
        );
      default:
        return DifficultyInfo(
          title: 'Unknown',
          description: 'Unknown difficulty level.',
          color: Colors.grey,
          icon: Icons.help,
        );
    }
  }

  void _startGame(BuildContext context, String difficulty) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GameScreenProvider(difficulty: difficulty),
      ),
    );
  }
}

class GameScreenProvider extends StatefulWidget {
  final String difficulty;

  const GameScreenProvider({super.key, required this.difficulty});

  @override
  State<GameScreenProvider> createState() => _GameScreenProviderState();
}

class _GameScreenProviderState extends State<GameScreenProvider>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => GameViewModel(this),
      child: GameScreen(difficulty: widget.difficulty),
    );
  }
}

class DifficultyInfo {
  final String title;
  final String description;
  final Color color;
  final IconData icon;

  DifficultyInfo({
    required this.title,
    required this.description,
    required this.color,
    required this.icon,
  });
}
