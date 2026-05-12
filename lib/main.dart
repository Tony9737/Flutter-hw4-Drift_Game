import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hw4_driftgame/main_menu.dart';

import 'game/sea_drift_game.dart';
import 'models/game_difficulty.dart';
import 'overlays/game_over_overlay.dart';
import 'overlays/hud_overlay.dart';
import 'overlays/pause_overlay.dart';
import 'services/audio_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化音效管理器並預載入
  await AudioManager().init();
  runApp(const SeaDriftApp());
}

/// 程式入口，配置 MaterialApp 與 GameWidget
class SeaDriftApp extends StatefulWidget {
  const SeaDriftApp({super.key});

  @override
  State<SeaDriftApp> createState() => _SeaDriftAppState();
}

class _SeaDriftAppState extends State<SeaDriftApp> {
  SeaDriftGame? _game;

  void _returnToMenu() {
    setState(() {
      _game = null;
    });
  }

  void _startGame({
    required GameDifficulty difficulty,
    required Color carColor,
  }) {
    setState(() {
      _game = SeaDriftGame(
        difficulty: difficulty,
        carBodyColor: carColor,
        onReturnToMenu: _returnToMenu,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B3D5B),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: _game == null
          ? MainMenu(onStart: _startGame)
          : Scaffold(
              body: SafeArea(
                child: GameWidget<SeaDriftGame>(
                  game: _game!,
                  overlayBuilderMap: {
                    'hud': (context, game) => HudOverlay(game: game),
                    'pause': (context, game) => PauseOverlay(game: game),
                    'gameOver': (context, game) => GameOverOverlay(game: game),
                  },
                  initialActiveOverlays: const ['hud'],
                ),
              ),
            ),
    );
  }
}

