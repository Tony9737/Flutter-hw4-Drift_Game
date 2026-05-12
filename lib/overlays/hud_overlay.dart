import 'package:flutter/material.dart';
import '../models/customized_slider_theme.dart';

import '../constants/app_colors.dart';

/// 由 sea_drift_game.dart 中的 SeaDriftGame 類引用
/// 這個檔案定義 HUD UI 類

/// 遊戲中的 UI Overlay（生命、分數、Slider、天氣）
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final dynamic game; // SeaDriftGame

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            // --- 1. 頂部資訊列 (已填滿整列並加上標籤) ---
            _buildTopBar(),

            const Spacer(),

            // --- 2. 事件提示區 (已移到下方) ---
            _buildToastMessage(),
            const SizedBox(height: 10),

            // --- 3. 底部操作面板 (含自動復位 Slider) ---
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  /// 頂部狀態欄：使用 MainAxisAlignment.spaceBetween 填滿整列
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, // 讓元素填滿整列
        children: [
          // 生命值
          ValueListenableBuilder<int>(
            valueListenable: game.life,
            builder: (context, value, _) {
              return Row(
                children: List.generate(3, (index) {
                  return Icon(
                    index < value ? Icons.favorite : Icons.favorite_border,
                    color: index < value ? AppColors.healthRed : Colors.white24,
                    size: 20,
                  );
                }),
              );
            },
          ),

          // 分數 (加上 "Score" 標籤)
          ValueListenableBuilder<double>(
            valueListenable: game.score,
            builder: (context, value, _) {
              return Text(
                'Score: ${_formatScore(value)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              );
            },
          ),

          // 天氣 (加上 "天氣" 標籤與圖示)
          Row(
            children: [
              const Text(
                '天氣: ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ValueListenableBuilder<String>(
                valueListenable: game.weatherState,
                builder: (context, weather, _) =>
                    Icon(_weatherIcon(weather), color: Colors.white, size: 20),
              ),
            ],
          ),

          // 計時器
          ValueListenableBuilder<double>(
            valueListenable: game.playTime,
            builder: (context, time, _) => Text(
              _formatTime(time),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),

          // 暫停
          GestureDetector(
            onTap: () => game.isRaceStarted ? game.pauseGame() : null,
            child: const Icon(
              Icons.pause_circle_filled,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }

  /// 中間訊息區 (Toast)：現已位於底部面板上方
  Widget _buildToastMessage() {
    return ValueListenableBuilder<String>(
      valueListenable: game.toast,
      builder: (context, value, _) {
        if (value.isEmpty) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.edgeYellow.withOpacity(0.5)),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }

  /// 底部控制面板
  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.hudBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hudBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '閃避海浪塊，別掉進海裡', // 這邊看要不要改玩家名
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ValueListenableBuilder<double>(
                valueListenable: game.boostTimer,
                builder: (context, value, _) {
                  return Icon(
                    Icons.bolt,
                    color: value > 0 ? AppColors.nitroCyan : Colors.white12,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 氮氣進度條
          ValueListenableBuilder<double>(
            valueListenable: game.boostTimer,
            builder: (context, value, _) {
              return LinearProgressIndicator(
                value: (value / 5).clamp(0, 1),
                minHeight: 6,
                backgroundColor: Colors.white10,
                color: AppColors.nitroCyan,
                borderRadius: BorderRadius.circular(10),
              );
            },
          ),
          const SizedBox(height: 15),
          // --- 自動復位 Slider ---
          ValueListenableBuilder<double>(
            valueListenable: game.steering,
            builder: (context, value, _) {
              return SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackShape: CenterOutSliderTrackShape(),
                  trackHeight: 12,
                  activeTrackColor: const Color(0xFFFFD166),
                  inactiveTrackColor: Colors.white12,
                  thumbColor: Colors.white,
                  showValueIndicator: ShowValueIndicator.onDrag, // 顯示拉到哪裡
                  valueIndicatorColor: AppColors.edgeYellow,
                  valueIndicatorTextStyle: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: Slider(
                  min: -1,
                  max: 1,
                  value: value,
                  label: value > 0
                      ? '右轉 ${value.toStringAsFixed(1)}'
                      : '左轉 ${value.toStringAsFixed(1)}',
                  onChanged: (v) => game.setSteering(v),
                  onChangeEnd: (v) => game.setSteering(0.0), // 自動復位：手指放開後回到 0
                ),
              );
            },
          ),
          const Text(
            '放開滑桿自動回正',
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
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

IconData _weatherIcon(String value) {
  switch (value) {
    case '強陣風':
      return Icons.air;
    case '亂流側風':
      return Icons.waves;
    case '驟雨濕滑':
      return Icons.grain;
    default:
      return Icons.wb_sunny_outlined;
  }
}
