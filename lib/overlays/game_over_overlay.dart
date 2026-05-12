import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// 遊戲結束畫面 Overlay
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.game});

  final dynamic game; // SeaDriftGame

  // 定義幽默詞條清單
  static final List<String> _funnySlogansInSea = [
    '你不是在甩尾，你是在幫大海做人工魚礁。',
    '基隆港的魚都在笑你，真的。',
    '這波操作，海龍王給 8.7 分，不能再高了。',
    '你這不是開車，是打算開去釣魚吧？',
    '車子進水了，但你的腦袋好像進更多。',
    '下次記得帶泳衣，我看你挺喜歡下水的。',
    '填海計畫進行中，感謝您的肉身參與。',
    '恭喜獲得稱號：【海中亡者】。',
  ];

  static final List<String> _funnySlogansOntoBlock = [
    '你不是在甩尾，你是在跟大海談判。',
    '海防部隊表示：感謝您捐贈一台報廢車。',
    '基隆港的魚都在笑你，真的。',
    '消波塊：「終於有人來陪我聊天了。」',
    '填海計畫進行中，感謝您的肉身參與。',
  ];

  @override
  Widget build(BuildContext context) {
    // 根據死亡原因選擇幽默詞條
    String slogan;
    if (game.deathReason.value == 'sea') {
      slogan = (_funnySlogansInSea..shuffle()).first;
    } else if (game.deathReason.value == 'block') {
      slogan = (_funnySlogansOntoBlock..shuffle()).first;
    } else {
      slogan = '遊戲結束了，但你的故事還沒結束。';
    }

    return Container(
      color: AppColors.gameOverOverlay,
      child: Center(
        child: Container(
          width: 320,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.gameOverBackground),
            boxShadow: const [
              BoxShadow(
                blurRadius: 24,
                color: Colors.black45,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '遊戲結束',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<double>(
                valueListenable: game.playTime,
                builder: (context, value, _) {
                  return Text(
                    '遊玩時間：${_formatTime(value)}',
                    style: const TextStyle(fontSize: 18),
                  );
                },
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<double>(
                valueListenable: game.score,
                builder: (context, value, _) {
                  return Text(
                    '最終分數：${_formatScore(value)}',
                    style: const TextStyle(fontSize: 18),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                slogan,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: game.restart,
                  icon: const Icon(Icons.refresh),
                  label: const Text('再玩一次'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: game.onReturnToMenu,
                  icon: const Icon(Icons.home),
                  label: const Text('返回主選單'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatScore(double value) {
  final abs = value.abs();
  if (abs >= 1000000000) {
    return '${(value / 1000000000).toStringAsFixed(1)}B';
  }
  if (abs >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (abs >= 10000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  return value.toStringAsFixed(0);
}

String _formatTime(double seconds) {
  final totalSeconds = seconds.floor();
  final minutes = totalSeconds ~/ 60;
  final remainingSeconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
}
