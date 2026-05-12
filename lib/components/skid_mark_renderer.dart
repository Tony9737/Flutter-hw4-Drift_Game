import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/sea_drift_game.dart';

/// 負責渲染輪胎印與復古 8-bit 風格甩尾煙霧效果
class SkidMarkRenderer extends Component with HasGameReference<SeaDriftGame> {
  final List<_SkidPair> _marks = <_SkidPair>[];
  final List<_SmokeParticle> _particles = <_SmokeParticle>[];
  final math.Random _random = math.Random();

  final Paint _skidPaint = Paint()
    ..color = Colors.black
    ..strokeWidth = 0.11
    ..strokeCap = StrokeCap.square // 輪胎印也改用方頭，更有復古感
    ..style = PaintingStyle.stroke;

  // 8-bit 風格不使用抗鋸齒 (Anti-alias)
  final Paint _smokePaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = false; 

  void clearMarks() {
    _marks.clear();
    _particles.clear();
  }
  

  @override
  void update(double dt) {
    // 1. 更新輪胎印生命週期
    if (_marks.isNotEmpty) {
      for (final mark in _marks) {
        mark.life -= dt * 0.55;
      }
      _marks.removeWhere((mark) => mark.life <= 0);
    }

    // 2. 更新煙霧粒子生命週期與物理
    if (_particles.isNotEmpty) {
      for (final particle in _particles) {
        particle.update(dt);
      }
      _particles.removeWhere((particle) => particle.life <= 0);
    }

    if (game.isGameOver.value || !game.isRaceStarted) {
      return;
    }

    final car = game.car;
    // 假設 CarBody 中有實作 isDrifting 方法
    final isDrifting = car.isDrifting(game.steering.value);

    if (!isDrifting) {
      return;
    }

    // 計算後輪位置
    final forward = Vector2(math.sin(car.body.angle), -math.cos(car.body.angle));
    final right = Vector2(-forward.y, forward.x);
    final rearCenter = car.position - forward * (car.size.y * 0.42);
    final halfTrack = car.size.x * 0.33;
    
    final leftPos = rearCenter - right * halfTrack;
    final rightPos = rearCenter + right * halfTrack;

    // 3. 增加輪胎印
    _marks.add(_SkidPair(left: leftPos, right: rightPos));
    if (_marks.length > 240) {
      _marks.removeRange(0, _marks.length - 240);
    }

    // 4. 生成煙霧粒子 (提高生成機率，但粒子變很小)
    if (_random.nextDouble() < 0.8) {
      _spawnSmoke(leftPos);
      _spawnSmoke(rightPos);
    }
  }

  void _spawnSmoke(Vector2 position) {
    // 1. 調整起始尺寸：從 0.08 提高到 0.3 ~ 0.5 左右，更有存在感
    final double initialSize = 0.3 + _random.nextDouble() * 0.2; 
    
    // 2. 增加擴散速度：讓煙霧往四周炸開的感覺更強
    final Vector2 spreadVelocity = Vector2(
      (_random.nextDouble() - 0.5) * 2.5, // 橫向擴散
      (_random.nextDouble() - 0.5) * 2.5, // 縱向擴散
    );

    _particles.add(_SmokeParticle(
      position: position.clone(),
      velocity: spreadVelocity,
      maxLife: 0.8 + _random.nextDouble() * 0.4, // 生命週期稍微拉長
      size: initialSize,
    ));
  }

  @override
  void render(Canvas canvas) {
    // 渲染輪胎印
    if (_marks.length >= 2) {
      for (var i = 1; i < _marks.length; i++) {
        final prev = _marks[i - 1];
        final current = _marks[i];
        final alpha = (prev.life < current.life ? prev.life : current.life).clamp(0.0, 1.0);

        _skidPaint.color = Colors.black.withValues(alpha: 0.32 * alpha);
        canvas.drawLine(Offset(prev.left.x, prev.left.y), Offset(current.left.x, current.left.y), _skidPaint);
        canvas.drawLine(Offset(prev.right.x, prev.right.y), Offset(current.right.x, current.right.y), _skidPaint);
      }
    }

    // 渲染復古煙霧粒子 (Small Boxes)
    for (final particle in _particles) {
      final opacity = (particle.life / particle.maxLife).clamp(0.0, 1.0);
      
      // 8-bit 通常用色塊，這裡使用較高的不透明度，淡出更直接
      _smokePaint.color = Colors.white.withValues(alpha: (0.7 * opacity).clamp(0.0, 1.0));
      
      final s = particle.size;
      // 繪製正方形以模擬像素點
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(particle.position.x, particle.position.y),
          width: s,
          height: s,
        ),
        _smokePaint,
      );
    }
  }
}

class _SkidPair {
  _SkidPair({required this.left, required this.right}) : life = 1;
  final Vector2 left;
  final Vector2 right;
  double life;
}

class _SmokeParticle {
  _SmokeParticle({
    required this.position,
    required this.velocity,
    required this.maxLife,
    required this.size,
  }) : life = maxLife;

  Vector2 position;
  Vector2 velocity;
  double life;
  final double maxLife;
  final double size;

  void update(double dt) {
    position += velocity * dt;
    life -= dt;
    // 依然保留空氣阻力，讓像素點慢慢停下
    velocity *= 0.92;
  }
}