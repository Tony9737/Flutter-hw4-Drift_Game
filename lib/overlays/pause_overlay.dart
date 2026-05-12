import 'package:flutter/material.dart';
import '../components/settings_dialog.dart'; // 稍後建立的通用彈窗

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});

  final dynamic game;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54, // 半透明背景
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('遊戲暫停', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
            const SizedBox(height: 40),
            _buildPauseButton(
              label: '繼續遊戲',
              icon: Icons.play_arrow,
              onTap: game.resumeGame,
            ),
            const SizedBox(height: 20),
            _buildPauseButton(
              label: '音效設定',
              icon: Icons.settings,
              onTap: () => showDialog(
                context: context,
                builder: (context) => const SettingsDialog(),
              ),
            ),
            const SizedBox(height: 20),
            _buildPauseButton(
              label: '返回主選單',
              icon: Icons.home,
              onTap: game.onReturnToMenu,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPauseButton({required String label, required IconData icon, required VoidCallback onTap}) {
    return SizedBox(
      width: 220,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          backgroundColor: const Color(0xFF102A43),
        ),
      ),
    );
  }
}