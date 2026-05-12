import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/sea_drift_game.dart';
import 'models/game_difficulty.dart';
import 'overlays/game_over_overlay.dart';
import 'overlays/hud_overlay.dart';
import 'overlays/pause_overlay.dart';
import 'services/ranking_services.dart';

void main() {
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

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, required this.onStart});

  final void Function({
    required GameDifficulty difficulty,
    required Color carColor,
  })
  onStart;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  GameDifficulty _difficulty = GameDifficulty.medium;
  int _carColorIndex = 0;

  // 模擬本機排行榜資料 (實務上可透過 shared_preferences 讀取)
  List<Map<String, dynamic>> _rankings = [];

  static const List<Color> _carColors = <Color>[
    Color(0xFFF5F7FA),
    Color(0xFFFF6B6B),
    Color(0xFF7EE7FF),
    Color(0xFF95D5B2),
  ];
  static const List<String> _carColorNames = <String>['白', '紅', '青', '綠'];

  void _showInstructionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF102A43),
        title: const Row(
          children: [
            Icon(Icons.help_outline, color: Colors.amber),
            SizedBox(width: 10),
            Text('如何遊玩', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BulletPoint(text: '拖曳下方滑桿控制賽車轉向，放開會自動回正。'),
                _BulletPoint(text: '閃避消波塊，撞擊會扣除生命值（左上角愛心）。'),
                _BulletPoint(text: '路緣沒有護欄，掉進大海將直接結束遊戲。'),
                _BulletPoint(text: '拾取藍色閃電可獲得氮氣加速，速度更快但也更難控制。'),
                _BulletPoint(text: '拾取白色方塊（豆腐）可恢復生命值。'),
                _BulletPoint(text: '注意天氣：強風會讓車子往側邊偏移，需不斷微調方向。'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  /// 顯示排行榜彈窗
  void _showRankingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF102A43),
        title: const Row(
          children: [
            Icon(Icons.emoji_events_outlined, color: Colors.amber),
            SizedBox(width: 10),
            Text('本機紀錄', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: _rankings.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    '尚無紀錄，快去甩尾吧！',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _rankings.length,
                  separatorBuilder: (_, _) =>
                      const Divider(color: Colors.white10),
                  itemBuilder: (context, index) {
                    final record = _rankings[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Colors.amber.withOpacity(0.2),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(color: Colors.amber),
                        ),
                      ),
                      title: Text(
                        'Score: ${record['score'].toInt()}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        record['difficulty'],
                        style: const TextStyle(color: Colors.white54),
                      ),
                      trailing: Text(
                        record['time'],
                        style: const TextStyle(
                          color: Colors.white70,
                          fontFamily: 'monospace',
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadRankings();
  }

  Future<void> _loadRankings() async {
    final data = await RankingService.getRankings();
    setState(() {
      _rankings = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B3D5B), Color(0xFF061D2C)],
          ),
        ),
        child: Center(
          // 主選單保持居中，不再需要大範圍捲動
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. 原有的遊戲設定 Card
                  _buildSettingsCard(),

                  const SizedBox(height: 20),

                  // 2. 新增：功能按鈕列 (排行榜與說明)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showRankingsDialog(context),
                          icon: const Icon(
                            Icons.emoji_events_outlined,
                            size: 20,
                          ),
                          label: const Text('排行榜'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showInstructionsDialog(context),
                          icon: const Icon(Icons.help_outline, size: 20),
                          label: const Text('遊戲說明'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 將原本的設定邏輯抽離成一個 Widget 函數
  Widget _buildSettingsCard() {
    return Card(
      color: const Color(0xFF102A43),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Colors.white24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '藤原填海',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 24),
            const Text('難度', style: TextStyle(fontWeight: FontWeight.w700)),
            Wrap(
              spacing: 8,
              children: GameDifficulty.values
                  .map(
                    (d) => ChoiceChip(
                      label: Text(d.label),
                      selected: _difficulty == d,
                      onSelected: (_) => setState(() => _difficulty = d),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            const Text('車輛顏色', style: TextStyle(fontWeight: FontWeight.w700)),
            Wrap(
              spacing: 8,
              children: List.generate(
                _carColors.length,
                (index) => ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: _carColors[index]),
                  label: Text(_carColorNames[index]),
                  selected: _carColorIndex == index,
                  onSelected: (_) => setState(() => _carColorIndex = index),
                ),
              ),
            ),
            const SizedBox(height: 26),
            FilledButton.icon(
              onPressed: () => widget.onStart(
                difficulty: _difficulty,
                carColor: _carColors[_carColorIndex],
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('開始遊戲', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}

// 輔助組件：列表點
class _BulletPoint extends StatelessWidget {
  final String text;
  const _BulletPoint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: Colors.amber, fontSize: 18)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
