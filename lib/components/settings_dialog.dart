import 'package:flutter/material.dart';
import '../services/audio_manager.dart';
import '../services/settings_service.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  final audio = AudioManager();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF102A43),
      title: const Text('遊戲設定', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSlider('BGM 音量', audio.bgmVolume, (v) {
            audio.updateBgmVolume(v);
            _save();
          }),
          _buildSlider('特效音量', audio.sfxVolume, (v) {
            audio.sfxVolume = v;
            _save();
          }),
          const SizedBox(height: 10),
          const Text('BGM 選擇', style: TextStyle(color: Colors.white70)),
          DropdownButton<int>(
            dropdownColor: const Color(0xFF102A43),
            isExpanded: true,
            value: audio.selectedBgmIndex,
            items: [
              const DropdownMenuItem(
                value: -1,
                child: Text('隨機播放', style: TextStyle(color: Colors.white)),
              ),
              ...List.generate(
                audio.bgmPlaylist.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(
                    '音樂 ${i + 1}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
            onChanged: (index) {
              if (index != null) {
                setState(() {
                  audio.selectedBgmIndex = index;
                });

                // 傳入 force: true 來強制停止舊歌並播放新歌
                audio.playBGM(force: true);

                // 儲存到 SharedPreferences
                SettingsService.saveSettings(
                  bgmVol: audio.bgmVolume,
                  sfxVol: audio.sfxVolume,
                  bgmIndex: audio.selectedBgmIndex,
                );
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('關閉'),
        ),
      ],
    );
  }

  void _save() {
    SettingsService.saveSettings(
      bgmVol: audio.bgmVolume,
      sfxVol: audio.sfxVolume,
      bgmIndex: audio.selectedBgmIndex,
    );
    setState(() {});
  }

  Widget _buildSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        Slider(value: value, onChanged: onChanged),
      ],
    );
  }
}
