import 'dart:math' as math;
import 'dart:async' as async;
import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../components/car_body.dart';
import '../models/game_difficulty.dart';
import '../components/road_renderer.dart';
import '../components/skid_mark_renderer.dart';
import '../models/track_hazard.dart';
import '../services/road_generator.dart';
import '../services/ranking_services.dart';
import '../services/audio_manager.dart';

enum _WeatherEventKind { calm, gust, crosswind, rainSquall }

/// 繼承 Forge2DGame，負責遊戲主邏輯與狀態控管
class SeaDriftGame extends Forge2DGame {
  SeaDriftGame({
    required this.difficulty,
    required this.carBodyColor,
    this.onReturnToMenu,
  }) : super(gravity: Vector2.zero(), zoom: 18);

  final GameDifficulty difficulty;
  final Color carBodyColor;

  final RoadGenerator _roadGenerator = RoadGenerator();
  final math.Random _random = math.Random();
  final List<TrackHazard> hazards = <TrackHazard>[];
  bool _carReady = false;

  late final CarBody car;
  late final RoadRenderer roadRenderer;
  late final SkidMarkRenderer skidMarkRenderer;

  final ValueNotifier<int> life = ValueNotifier<int>(3);
  final ValueNotifier<double> score = ValueNotifier<double>(0);
  final ValueNotifier<bool> isGameOver = ValueNotifier<bool>(false);
  final ValueNotifier<double> steering = ValueNotifier<double>(0);
  final ValueNotifier<double> boostTimer = ValueNotifier<double>(0);
  final ValueNotifier<String> toast = ValueNotifier<String>('');
  final ValueNotifier<double> currentSpeed = ValueNotifier<double>(0);
  final ValueNotifier<double> windStrengthRaw = ValueNotifier<double>(0);
  final ValueNotifier<String> weatherState = ValueNotifier<String>('晴朗');
  final ValueNotifier<double> playTime = ValueNotifier<double>(0);
  final ValueNotifier<String> deathReason = ValueNotifier<String>('none');

  VoidCallback? onReturnToMenu;

  double _toastTimer = 0;
  double _survivalTime = 0;
  double _cameraAngle = 0;
  bool _isRaceStarted = false;
  bool _isPaused = false;
  double _itemScoreBonus = 0;
  _WeatherEventKind _weatherEvent = _WeatherEventKind.calm;
  double _weatherTimer = 0;
  double _windBias = 0;
  double _speedPenalty = 1.0;
  double _windToastCooldown = 0;
  async.Timer? _difficultyTimer;
  async.Timer? _countdownTimer;
  double _driftDebounceTimer = 0;

  bool get isRaceStarted => _isRaceStarted;
  bool get isPausedGame => _isPaused;

  double get currentBaseSpeed {
    final config = difficulty.config;
    final timeProgress = math.min(1.0, _survivalTime / 30.0);
    return _lerpDouble(config.startSpeed, config.maxSpeed, timeProgress) *
        _speedPenalty;
  }

  @override
  Color backgroundColor() => const Color(0xFF0B3D5B);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    camera.viewfinder.anchor = Anchor.center;
    _roadGenerator.reset(
      difficulty: 1.0,
      obstacleFrequencyMultiplier: difficulty.config.obstacleFrequency,
    );

    roadRenderer = RoadRenderer(
      roadGenerator: _roadGenerator,
      hazards: hazards,
      viewCenterProvider: () => _carReady ? car.position : Vector2.zero(),
      windStrengthProvider: () => windStrengthRaw.value,
      cameraAngleProvider: () => camera.viewfinder.angle,
    );
    world.add(roadRenderer);

    skidMarkRenderer = SkidMarkRenderer();
    world.add(skidMarkRenderer);

    car = CarBody(
      size: Vector2(1.7, 3.2),
      initialPosition: Vector2(0, -2),
      bodyColor: carBodyColor,
      onReady: () {
        _carReady = true;
        camera.viewfinder.position = car.position.clone();
      },
      onHitObstacle: _hitObstacle,
      onCollectNitro: _collectNitro,
    );
    world.add(car);

    _spawnInitialRoad();
    _resetWeatherSystem();
    _startCountdown();
  }

  bool _wasDrifting = false;
  final AudioManager _audio = AudioManager();

  @override
  void update(double dt) {
    super.update(dt);

    if (isGameOver.value || !_carReady || !_isRaceStarted) {
      _audio.stopDrift(); // 確保結束時音效停止
      return;
    }

    // --- 甩尾音效 Callback 邏輯 ---
    final isCurrentlyDrifting = car.isDrifting(steering.value);
  
  if (isCurrentlyDrifting != _wasDrifting) {
    // 只有當狀態改變持續超過 0.1 秒才切換音效，防止細微抖動導致頻繁切換
    _driftDebounceTimer += dt;
    if (_driftDebounceTimer > 0.1) {
      if (isCurrentlyDrifting) {
        _audio.startDrift();
      } else {
        _audio.stopDrift();
      }
      _wasDrifting = isCurrentlyDrifting;
      _driftDebounceTimer = 0;
    }
  } else {
    _driftDebounceTimer = 0;
  }

    _survivalTime += dt;
    playTime.value = _survivalTime;
    currentSpeed.value = car.body.linearVelocity.length;

    if (boostTimer.value > 0) {
      boostTimer.value = math.max(0, boostTimer.value - dt);
    }

    if (_toastTimer > 0) {
      _toastTimer -= dt;
      if (_toastTimer <= 0) {
        toast.value = '';
      }
    }

    if (_windToastCooldown > 0) {
      _windToastCooldown = math.max(0, _windToastCooldown - dt);
    }

    _updateWeatherSystem(dt);
    _applySeaBreeze(dt);

    _roadGenerator.ensureAhead(car.position);
    _trimOldHazards();

    final projection = _roadGenerator.project(car.position);
    if (projection.lateralDistance > _roadGenerator.roadWidth * 0.5 + 0.6) {
      deathReason.value = 'sea';
      _endGame('你掉進海裡了');
      return;
    }

    car.step(
      dt: dt,
      steeringInput: steering.value,
      nitroActive: boostTimer.value > 0,
      baseSpeed: currentBaseSpeed,
      drifting: car.isDrifting(steering.value),
    );

    score.value = car.distanceBonus + _itemScoreBonus;
    _checkHazardCollisions();

    camera.viewfinder.position = car.position.clone();
    final targetAngle = car.body.angle;
    _cameraAngle = _lerpDouble(_cameraAngle, targetAngle, 0.12);
    camera.viewfinder.angle = _cameraAngle;
  }

  void setSteering(double value) {
    steering.value = value.clamp(-1.0, 1.0);
  }

  void pauseGame() {
    if (isGameOver.value || _isPaused) {
      return;
    }

    _isPaused = true;
    _difficultyTimer?.cancel();
    pauseEngine();
    overlays.add('pause');
  }

  void resumeGame() {
    if (isGameOver.value || !_isPaused) {
      return;
    }

    _isPaused = false;
    overlays.remove('pause');
    if (_isRaceStarted) {
      _startDifficultyTimer();
    }
    resumeEngine();
  }

  void restart() {
    if (!_carReady) {
      return;
    }

    _isPaused = false;
    overlays.remove('pause');
    resumeEngine();

    hazards.clear();
    life.value = 3;
    score.value = 0;
    isGameOver.value = false;
    steering.value = 0;
    boostTimer.value = 0;
    toast.value = '';
    _toastTimer = 0;
    _survivalTime = 0;
    playTime.value = 0;
    _cameraAngle = 0;
    _isRaceStarted = false;
    _itemScoreBonus = 0;
    _windToastCooldown = 0;
    skidMarkRenderer.clearMarks();
    _resetWeatherSystem();

    _difficultyTimer?.cancel();
    _countdownTimer?.cancel();
    _roadGenerator.reset(
      difficulty: 1.0,
      obstacleFrequencyMultiplier: difficulty.config.obstacleFrequency,
    );
    _spawnInitialRoad();
    car.reset(position: Vector2(0, -2));
    camera.viewfinder.position = car.position.clone();
    camera.viewfinder.angle = 0;
    _startCountdown();

    overlays.remove('gameOver');
    overlays.add('hud');
  }

  void _spawnInitialRoad() {
    _roadGenerator.ensureAhead(Vector2(0, -80));
    hazards.addAll(_roadGenerator.drainNewHazards());
  }

  void _hitObstacle(TrackHazard hazard) {
    if (isGameOver.value || hazard.consumed) {
      return;
    }

    _audio.playBlockHit(); // 播放撞擊聲
    hazard.consumed = true;
    hazard.fadeTimer = 0.4;
    life.value -= 1;
    toast.value = '撞到消波塊';
    _toastTimer = 1.2;

    if (life.value <= 0) {
      deathReason.value = 'block';
      _endGame('消波塊把你帶走了');
    }
  }

  void _collectNitro(TrackHazard hazard) {
    if (isGameOver.value || hazard.consumed) {
      return;
    }

    _audio.playNitroCollect(); // 播放道具聲
    hazard.consumed = true;
    hazard.fadeTimer = 0.25;
    boostTimer.value = math.min(boostTimer.value + 2.2, 5.0);
    _itemScoreBonus += 50;
    score.value = car.distanceBonus + _itemScoreBonus;
    toast.value = '氮氣補給! +50分';
    _toastTimer = 1.0;
  }

  void _collectTofu(TrackHazard hazard) {
    if (isGameOver.value || hazard.consumed) return;

    hazard.consumed = true;
    hazard.fadeTimer = 0.3;

    // 回血邏輯：上限 3 顆心
    if (life.value < 3) {
      life.value += 1;
      toast.value = '獲得外送豆腐，體力恢復！';
    } else {
      _itemScoreBonus += 100;
      score.value = car.distanceBonus + _itemScoreBonus;
      toast.value = '極致美味的豆腐！ +100分';
    }
    _toastTimer = 1.0;
  }

  void _checkHazardCollisions() {
    for (final hazard in hazards) {
      if (hazard.consumed) continue;

      final distance = car.position.distanceTo(hazard.position);
      if (distance < (car.collisionRadius + hazard.radius)) {
        if (hazard.kind == TrackHazardKind.block) {
          _hitObstacle(hazard);
        } else if (hazard.kind == TrackHazardKind.nitro) {
          _collectNitro(hazard);
        } else if (hazard.kind == TrackHazardKind.tofu) {
          _collectTofu(hazard); // 新增呼叫
        }
      }
    }
  }

  void _trimOldHazards() {
    for (final hazard in hazards) {
      if (hazard.consumed) {
        hazard.fadeTimer -= 0.016;
      }
    }

    hazards.removeWhere((hazard) {
      final tooFarBehind = hazard.position.y > car.position.y + 100;
      return (hazard.consumed && hazard.fadeTimer <= 0) || tooFarBehind;
    });

    hazards.addAll(_roadGenerator.drainNewHazards());
  }

  String _formatTime(double seconds) {
    final totalSeconds = seconds.floor();
    final minutes = totalSeconds ~/ 60;
    final remainingSeconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  // 修改 _endGame 為非同步 (或者內部處理非同步)
  void _endGame(String reason) async {
    if (isGameOver.value) return;

    if (deathReason.value == 'sea') {
      _audio.playWaterSplash(); // 播放落水聲
    }
    _audio.stopDrift();

    _difficultyTimer?.cancel();
    _countdownTimer?.cancel();
    isGameOver.value = true;
    toast.value = reason;

    // --- 新增：寫入真實數據 ---
    await RankingService.saveRecord(
      score: score.value,
      difficulty: difficulty.label, // 使用 extension 取得的中文標籤
      time: _formatTime(playTime.value),
    );

    overlays.remove('hud');
    overlays.add('gameOver');
  }

  void _startDifficultyTimer() {
    _difficultyTimer?.cancel();
    _difficultyTimer = async.Timer.periodic(const Duration(seconds: 18), (_) {
      if (isGameOver.value || !_carReady || !_isRaceStarted) {
        return;
      }

      _roadGenerator.increaseDifficulty();
      toast.value = '海浪更狂暴了';
      _toastTimer = 0.9;
    });
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _isRaceStarted = false;

    var seconds = 3;
    toast.value = '$seconds...';
    _countdownTimer = async.Timer.periodic(const Duration(seconds: 1), (timer) {
      seconds -= 1;
      if (seconds > 0) {
        toast.value = '$seconds...';
        return;
      }

      toast.value = 'GO!';
      _toastTimer = 0.8;
      _isRaceStarted = true;
      _survivalTime = 0;
      playTime.value = 0;
      _resetWeatherSystem();
      _startDifficultyTimer();
      timer.cancel();
    });
  }

  void _resetWeatherSystem() {
    _weatherEvent = _WeatherEventKind.calm;
    _weatherTimer = 30.0;
    _windBias = 0;
    _speedPenalty = 1.0;
    windStrengthRaw.value = 0;
    weatherState.value = '晴朗';
  }

  void _updateWeatherSystem(double dt) {
    _weatherTimer = math.max(0, _weatherTimer - dt);
    if (_weatherTimer > 0) {
      return;
    }

    _triggerWeatherEvent(_pickWeatherEvent());
  }

  _WeatherEventKind _pickWeatherEvent() {
    if (_survivalTime < 30) {
      return _WeatherEventKind.calm;
    }

    final progress = ((_survivalTime - 30.0) / 90.0).clamp(0.0, 1.0);
    final calmWeight = math.max(0.35, 2.0 - progress * 1.2);
    final gustWeight = 1.0 + progress * 1.4;
    final crosswindWeight = 0.85 + progress * 0.55;
    final rainWeight = 0.45 + progress * 2.0;

    final total = calmWeight + gustWeight + crosswindWeight + rainWeight;
    final roll = _random.nextDouble() * total;
    if (roll < calmWeight) return _WeatherEventKind.calm;
    if (roll < calmWeight + gustWeight) return _WeatherEventKind.gust;
    if (roll < calmWeight + gustWeight + crosswindWeight) {
      return _WeatherEventKind.crosswind;
    }
    return _WeatherEventKind.rainSquall;
  }

  void _triggerWeatherEvent(_WeatherEventKind next) {
    _weatherEvent = next;
    _weatherTimer = _randomRange(15.0, 22.0);

    switch (next) {
      case _WeatherEventKind.calm:
        _windBias = 0;
        _speedPenalty = 1.0;
        weatherState.value = '晴朗';
        break;
      case _WeatherEventKind.gust:
        _windBias = _randomRange(1.1, 2.1) * (_random.nextBool() ? 1 : -1);
        _speedPenalty = 1.0;
        weatherState.value = '強陣風';
        break;
      case _WeatherEventKind.crosswind:
        _windBias = _random.nextBool() ? 0.7 : -0.7;
        _speedPenalty = 1.0;
        weatherState.value = '亂流側風';
        break;
      case _WeatherEventKind.rainSquall:
        _windBias = _randomRange(0.5, 1.2) * (_random.nextBool() ? 1 : -1);
        _speedPenalty = 0.9;
        weatherState.value = '驟雨濕滑';
        break;
    }

    toast.value = next == _WeatherEventKind.calm
        ? '海面暫時平穩'
        : '天氣變化：${weatherState.value}';
    _toastTimer = math.max(_toastTimer, 1.2);
  }

  void _applySeaBreeze(double dt) {
    final baseWave =
        math.sin(_survivalTime * 0.5) * difficulty.config.windFactor * 2.4;
    final crosswindPulse = _weatherEvent == _WeatherEventKind.crosswind
        ? math.sin(_survivalTime * 2.8) * 1.4
        : 0.0;
    final rainPulse = _weatherEvent == _WeatherEventKind.rainSquall
        ? math.sin(_survivalTime * 4.2) * 0.8
        : 0.0;
    final windStrength = baseWave + _windBias + crosswindPulse + rainPulse;

    windStrengthRaw.value = windStrength;
    final windForce = Vector2(windStrength * 85, 0) * dt;
    car.body.applyForce(windForce);

    if (_windToastCooldown == 0 && windStrength.abs() > 1.2) {
      toast.value = '強風注意！';
      _toastTimer = math.max(_toastTimer, 0.8);
      _windToastCooldown = 4.0;
    }
  }

  double _randomRange(double min, double max) {
    return min + (max - min) * _random.nextDouble();
  }

  @override
  void onRemove() {
    _difficultyTimer?.cancel();
    _countdownTimer?.cancel();
    super.onRemove();
  }
}

double _lerpDouble(double a, double b, double t) => a + (b - a) * t;
