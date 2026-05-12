import 'package:flutter/material.dart';
import 'package:flutter_hw4_driftgame/models/game_difficulty.dart';
import 'services/ranking_services.dart';
import 'services/audio_manager.dart';
import 'components/settings_dialog.dart';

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
  List<Map<String, dynamic>> _rankings = [];

  static const List<Color> _carColors = <Color>[
    Color(0xFFF5F7FA),
    Color(0xFFFF6B6B),
    Color(0xFF7EE7FF),
    Color(0xFF95D5B2),
  ];
  static const List<String> _carAssetNames = ['white', 'red', 'cyan', 'green'];
  static const List<String> _carColorNames = ['白', '紅', '青', '線']; // 配合圖中寫法

  @override
  void initState() {
    super.initState();
    _loadRankings();
    _loadInitialData();
  }

  Future<void> _loadRankings() async {
    final data = await RankingService.getRankings();
    setState(() => _rankings = data);
  }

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

  Future<void> _loadInitialData() async {
    await _loadRankings();
    // 確保設定加載完成後才播放音樂
    final audio = AudioManager();
    audio.playBGM();
  }

  // --- 新增設定彈窗 ---
  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const SettingsDialog(),
    ).then((_) => setState(() {})); // 關閉後刷新主頁狀態
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/background.png'), // 背景路徑
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    const Color(0xFF061626).withOpacity(0.8),
                    const Color(0xFF061626),
                  ],
                  stops: const [0.0, 0.4, 0.6],
                ),
              ),
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    const SizedBox(height: 320), // 預留空間給背景招牌與車輛
                    _buildMainTitle(),
                    const SizedBox(height: 30),

                    _buildSectionHeader('難度選擇'),
                    _buildDifficultyGrid(),
                    const SizedBox(height: 24),

                    _buildSectionHeader('車輛顏色'),
                    _buildCarColorGrid(),
                    const SizedBox(height: 24),

                    _buildSectionHeader('道具說明'),
                    _buildItemsDescription(),
                    const SizedBox(height: 40),

                    _buildStartButton(),
                    const SizedBox(height: 20),

                    _buildBottomActionButtons(context),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 20,
              child: IconButton(
                icon: const Icon(
                  Icons.settings,
                  color: Colors.white70,
                  size: 30,
                ),
                onPressed: () => _showSettingsDialog(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainTitle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 使用像素浪花 icon
        const Icon(Icons.waves, color: Color(0xFF4A90E2), size: 30),
        const SizedBox(width: 8),
        Image.asset('assets/images/Props/Tofu.png', width: 32, height: 32),
        const SizedBox(width: 12),
        const Text(
          '藤原填海',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            color: Colors.white,
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(width: 12),
        const Icon(Icons.waves, color: Color(0xFF4A90E2), size: 30),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Text(
            '/',
            style: TextStyle(
              color: Color(0xFF4A90E2),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyGrid() {
    return Row(
      children: GameDifficulty.values.map((d) {
        final isSelected = _difficulty == d;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _difficulty = d),
            child: _SelectionCard(
              isSelected: isSelected,
              child: Column(
                children: [
                  Icon(
                    _difficultyIcon(d),
                    color: isSelected ? Colors.white : Colors.white54,
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    d.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildStars(d),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCarColorGrid() {
    return Row(
      children: List.generate(_carColors.length, (index) {
        final isSelected = _carColorIndex == index;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _carColorIndex = index),
            child: _SelectionCard(
              isSelected: isSelected,
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/car/${_carAssetNames[index]}.png',
                    height: 32,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _carColorNames[index],
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildItemsDescription() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1B2A).withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildItemInfo(
            '消波塊',
            '撞擊扣血',
            'assets/images/Props/block.png',
            Colors.redAccent,
          ),
          _buildItemInfo(
            '豆腐',
            '撞擊回血',
            'assets/images/Props/Tofu.png',
            Colors.greenAccent,
          ),
          _buildItemInfo(
            'N2O',
            '撞擊加速',
            'assets/images/Props/NOs.png',
            Colors.lightBlueAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildItemInfo(String name, String desc, String asset, Color color) {
    return Expanded(
      child: Column(
        children: [
          Image.asset(asset, height: 44),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Text(
            desc,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton() {
    return GestureDetector(
      onTap: () => widget.onStart(
        difficulty: _difficulty,
        carColor: _carColors[_carColorIndex],
      ),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFFFFD166),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              // 左右兩側的棋盤格花紋
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: _buildCheckerPattern(),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: _buildCheckerPattern(),
              ),
              const Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '開始填海',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    SizedBox(width: 12),
                    Icon(Icons.play_arrow, color: Colors.black, size: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckerPattern() {
    return Container(
      width: 72,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(
            'assets/images/checked_pattern.png',
          ), // 請確保有此小圖，或用下方代碼繪製
          fit: BoxFit.fitHeight,
          opacity: 0.6,
        ),
        color: Colors.black12,
      ),
    );
  }

  Widget _buildBottomActionButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            Icons.emoji_events,
            '排行榜',
            () => _showRankingsDialog(context),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildActionButton(
            Icons.menu_book,
            '遊戲說明',
            () => _showInstructionsDialog(context),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 20, color: const Color(0xFFF0B429)),
      label: Text(label, style: const TextStyle(color: Colors.white)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF102A43).withOpacity(0.8),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Colors.white10),
        ),
      ),
    );
  }

  IconData _difficultyIcon(GameDifficulty d) => switch (d) {
    GameDifficulty.easy => Icons.directions_car_filled,
    GameDifficulty.medium => Icons.settings_input_component,
    GameDifficulty.hard => Icons.local_fire_department,
  };

  Widget _buildStars(GameDifficulty d) {
    int count = switch (d) {
      GameDifficulty.easy => 1,
      GameDifficulty.medium => 2,
      GameDifficulty.hard => 3,
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        3,
        (i) => Icon(
          Icons.star,
          size: 12,
          color: i < count ? const Color(0xFFF0B429) : Colors.white10,
        ),
      ),
    );
  }
}

class _SelectionCard extends StatelessWidget {
  final Widget child;
  final bool isSelected;
  const _SelectionCard({required this.child, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 5),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        // 選中時呈現半透明藍色背景
        color: isSelected
            ? const Color(0xFF4A90E2).withOpacity(0.2)
            : const Color(0xFF102A43).withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? const Color(0xFF4A90E2) : Colors.white10,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: const Color(0xFF4A90E2).withOpacity(0.4),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: child,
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
