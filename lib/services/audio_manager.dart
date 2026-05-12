import 'dart:math';
import 'package:flame_audio/flame_audio.dart';
import 'settings_service.dart';

class AudioManager {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  final Random _random = Random();

  // BGM 清單
  final List<String> bgmPlaylist = [
    'bgm/DJ Moxiie - Fighting Against The Odds.wav',
    'bgm/Ice 1 (Practice and Practice  Cloud Race, Necord version) - KartRider_ Drift Music Extended.mp3',
    'bgm/Kauzee 2 (Kauzee, the Land of Paradise) - KartRider_ Drift Music Extended.mp3',
    'bgm/Village 3 (Cutting through the Wind  Rush) - KartRider_ Drift Music Extended.mp3',
    'bgm/World (Miami Summer Festival) - KartRider_ Drift Music Extended.mp3',
    'bgm/World (New Taipei Tour) - KartRider_ Drift Music Extended.mp3',
    'bgm/World (Rio Downhill) - KartRider_ Drift Music Extended.mp3',
  ];

  // 用於控制甩尾循環音效的 Handle
  AudioPlayer? _driftPlayer;

  double bgmVolume = 0.5;
  double sfxVolume = 0.7;
  int selectedBgmIndex = -1; // -1 代表隨機

  /// 在 main.dart 初始化時呼叫
  Future<void> init() async {
    final settings = await SettingsService.loadSettings();
    bgmVolume = settings['bgmVol'];
    sfxVolume = settings['sfxVol'];
    selectedBgmIndex = settings['bgmIndex'];
    FlameAudio.audioCache.prefix = 'assets/sounds/';
    // 預載入所有音效以避免播放延遲
    await FlameAudio.audioCache.loadAll([
      'block.m4a',
      'NOs.m4a',
      'drift.m4a',
      'water-splash.mp3',
      ...bgmPlaylist,
    ]);

    // 甩尾音效建議使用 loop，因為甩尾是持續性的動作
    _driftPlayer = await FlameAudio.loopLongAudio('drift.m4a', volume: 0); 
    await _driftPlayer?.stop();
  }

  // --- BGM 控制 ---

  void playBGM({bool force = false}) {
    // 如果不是強制切換且正在撥放中，就直接返回
    if (!force && FlameAudio.bgm.isPlaying) return;

    // 如果要強制切換，先停止目前的音樂
    if (force) {
      FlameAudio.bgm.stop();
    }

    String track;
    // 檢查索引是否合法且不為隨機 (-1)
    if (selectedBgmIndex == -1) {
      track = bgmPlaylist[_random.nextInt(bgmPlaylist.length)];
    } else {
      // 確保索引不會越界
      final index = selectedBgmIndex.clamp(0, bgmPlaylist.length - 1);
      track = bgmPlaylist[index];
    }
    
    FlameAudio.bgm.play(track, volume: bgmVolume);
  }

  // 當使用者在設定中拉動 Slider 時呼叫
  void updateBgmVolume(double volume) {
    bgmVolume = volume;
    FlameAudio.bgm.audioPlayer.setVolume(volume);
  }

  // --- SFX 控制 ---

  void playBlockHit() => FlameAudio.play('block.m4a', volume: sfxVolume);

  void playNitroCollect() => FlameAudio.play('NOs.m4a', volume: sfxVolume);

  void playWaterSplash() => FlameAudio.play('water-splash.mp3', volume: sfxVolume);

  void startDrift() {
    if (_driftPlayer == null) return;
    _driftPlayer?.setVolume(sfxVolume); // 根據設定調整音量
    _driftPlayer?.resume(); // 使用 resume 而不是重新建立
  }

  void stopDrift() {
    _driftPlayer?.pause(); // 使用 pause，保留資源供下次使用
  }
}
