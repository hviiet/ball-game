import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'viewmodels/game_viewmodel.dart';
import 'views/difficulty_screen.dart';

void main() {
  runApp(const BallGameApp());
}

class BallGameApp extends StatelessWidget {
  const BallGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ball Connection Puzzle',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const BallGameProvider(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class BallGameProvider extends StatefulWidget {
  const BallGameProvider({super.key});

  @override
  State<BallGameProvider> createState() => _BallGameProviderState();
}

class _BallGameProviderState extends State<BallGameProvider>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => GameViewModel(this),
      child: const DifficultyScreen(),
    );
  }
}
