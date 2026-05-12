import 'dart:math' as math;
import 'package:flame/components.dart' hide Vector2;
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../models/track_hazard.dart';
import '../services/road_generator.dart';

/// 道路與海平面的繪製組件
class RoadRenderer extends Component with HasGameReference { // 加入 HasGameRef 以便加載圖片
  RoadRenderer({
    required this.roadGenerator,
    required this.hazards,
    required this.viewCenterProvider,
    required this.windStrengthProvider,
    required this.cameraAngleProvider,
  });

  // --- 道具貼圖變數 ---
  Sprite? _blockSprite;
  Sprite? _nitroSprite;
  Sprite? _tofuSprite;

  final RoadGenerator roadGenerator;
  final List<TrackHazard> hazards;
  final Vector2 Function() viewCenterProvider;
  final double Function() windStrengthProvider;
  final double Function() cameraAngleProvider;

  late final Paint _seaPaint;
  late final Paint _roadPaint;
  late final Paint _edgePaint;
  late final Paint _centerPaint;
  late final Paint _windParticlePaint;
  late final Paint _ripplePaint;
  late final Paint _reflectionPaint;
  late final Paint _mistPaint;
  late final Paint _sprayPaint;

  double _seaTime = 0; // 專屬於海水的計時器
  double _windTime = 0;

  @override
  void onLoad() async {
    super.onLoad();
    _initializePaints();

    // --- 載入道具貼圖 ---
    // Flame 的 loadSprite 預設從 assets/images/ 開始尋找
    _blockSprite = await game.loadSprite('Props/block.png');
    _nitroSprite = await game.loadSprite('Props/NOs.png');
    _tofuSprite = await game.loadSprite('Props/Tofu.png');
  }

  void _initializePaints() {
    _seaPaint = Paint()..color = AppColors.primary;
    _roadPaint = Paint()..color = AppColors.road;
    _edgePaint = Paint()
      ..color = AppColors.edgeYellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.12;
    _centerPaint = Paint()
      ..color = AppColors.centerLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.08;
    
    _windParticlePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.08;
    // 緩慢流動的波紋：半透明，稍微亮一點的顏色
    _ripplePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    // 水面反光：使用徑向漸層來模擬光斑
    _reflectionPaint = Paint()..style = PaintingStyle.fill;

    // 海霧粒子：極低透明度的白色
    _mistPaint = Paint()..color = Colors.white.withValues(alpha: 0.03);

    // 浪花濺射：高亮、細小的點
    _sprayPaint = Paint()..color = Colors.white.withValues(alpha: 0.2);
  }

  // 緩慢流動的波紋 (Ripples)
  void _renderSeaRipples(Canvas canvas, Vector2 center) {
    for (var i = 0; i < 5; i++) {
      final path = Path();
      final yOffset = center.y - 40 + (i * 20);
      final animationShift = _seaTime * 2.0;

      path.moveTo(center.x - 50, yOffset);
      for (double x = -50; x <= 50; x += 5) {
        final curveY = math.sin((x + animationShift + i) * 0.5) * 1.2;
        path.lineTo(center.x + x, yOffset + curveY);
      }
      canvas.drawPath(path, _ripplePaint);
    }
  }

  // 水面反光 (Reflections)
  void _renderWaterReflections(Canvas canvas, Vector2 center) {
    final rect = Rect.fromCenter(
      center: Offset(center.x + math.sin(_seaTime) * 5, center.y - 20),
      width: 60,
      height: 40,
    );

    _reflectionPaint.shader = RadialGradient(
      colors: [Colors.white.withValues(alpha: 0.08), Colors.transparent],
    ).createShader(rect);

    canvas.drawOval(rect, _reflectionPaint);
  }

  // 海霧粒子 (Sea Mist)
  void _renderSeaMist(Canvas canvas, Vector2 center) {
    for (var i = 0; i < 6; i++) {
      final x = center.x + math.cos(_seaTime * 0.2 + i) * 30;
      final y = center.y + math.sin(_seaTime * 0.3 + i) * 20;
      canvas.drawCircle(Offset(x, y), 15 + i * 5.0, _mistPaint);
    }
  }

  // 浪花濺射 (Wave Sprays)
  void _renderWaveSprays(Canvas canvas, Vector2 center) {
    final windStrength = windStrengthProvider().abs();
    if (windStrength < 0.5) return;

    final random = math.Random(42); // 固定種子確保粒子位置相對穩定
    for (var i = 0; i < 15; i++) {
      // 浪花出現在道路兩側
      final side = random.nextBool() ? 1 : -1;
      final x = center.x + (side * 8) + (random.nextDouble() * 5);
      final y = center.y + (random.nextDouble() * 40 - 20);

      final spraySize = random.nextDouble() * 0.2 * windStrength;
      canvas.drawCircle(Offset(x, y), spraySize, _sprayPaint);
    }
  }

  @override
  void render(Canvas canvas) {
    _seaTime += 0.016; // 更新海水動畫時間

    canvas.drawRect(
      const Rect.fromLTWH(-10000, -10000, 20000, 20000),
      _seaPaint,
    );

    final center = viewCenterProvider();

    _renderSeaRipples(canvas, center); // 緩慢波紋
    _renderWaterReflections(canvas, center); // 水面反光
    _renderSeaMist(canvas, center); // 海霧粒子

    if (roadGenerator.segments.isEmpty) {
      return;
    }

    final segments = roadGenerator.segments;

    final roadSurfacePath = Path();
    final leftEdgePath = Path();
    final rightEdgePath = Path();
    final centerLinePath = Path();

    final first = segments.first;
    roadSurfacePath.moveTo(first.start.left.x, first.start.left.y);
    leftEdgePath.moveTo(first.start.left.x, first.start.left.y);
    rightEdgePath.moveTo(first.start.right.x, first.start.right.y);
    centerLinePath.moveTo(first.start.center.x, first.start.center.y);

    for (var i = 0; i < segments.length - 1; i++) {
      final current = segments[i].end;
      final next = segments[i + 1].end;

      final midLeft = (current.left + next.left) / 2;
      final midRight = (current.right + next.right) / 2;
      final midCenter = (current.center + next.center) / 2;

      roadSurfacePath.quadraticBezierTo(
        current.left.x,
        current.left.y,
        midLeft.x,
        midLeft.y,
      );
      leftEdgePath.quadraticBezierTo(
        current.left.x,
        current.left.y,
        midLeft.x,
        midLeft.y,
      );
      rightEdgePath.quadraticBezierTo(
        current.right.x,
        current.right.y,
        midRight.x,
        midRight.y,
      );
      centerLinePath.quadraticBezierTo(
        current.center.x,
        current.center.y,
        midCenter.x,
        midCenter.y,
      );

      _renderWaveSprays(canvas, center);
    }

    final last = segments.last;
    roadSurfacePath.lineTo(last.end.left.x, last.end.left.y);
    roadSurfacePath.lineTo(last.end.right.x, last.end.right.y);

    for (var i = segments.length - 1; i > 0; i--) {
      final current = segments[i].start;
      final prev = segments[i - 1].start;
      final midRight = (current.right + prev.right) / 2;
      roadSurfacePath.quadraticBezierTo(
        current.right.x,
        current.right.y,
        midRight.x,
        midRight.y,
      );
    }
    roadSurfacePath.lineTo(first.start.right.x, first.start.right.y);
    roadSurfacePath.close();

    canvas.drawPath(roadSurfacePath, _roadPaint);
    canvas.drawPath(leftEdgePath, _edgePaint);
    canvas.drawPath(rightEdgePath, _edgePaint);
    _drawDashedPath(
      canvas,
      centerLinePath,
      _centerPaint,
      segments.first.start.center.y,
    );

    for (final hazard in hazards) {
      _renderHazard(canvas, hazard);
    }

    _windTime += 0.016;
    _renderWindParticles(
      canvas,
      center: viewCenterProvider(),
      windStrength: windStrengthProvider(),
    );
  }

  /// 修改後的道具渲染方法：使用 Sprite 代替 Canvas 幾何繪圖
  void _renderHazard(Canvas canvas, TrackHazard hazard) {
  if (hazard.consumed && hazard.fadeTimer <= 0) return;

  Sprite? targetSprite;
  switch (hazard.kind) {
    case TrackHazardKind.block: targetSprite = _blockSprite; break;
    case TrackHazardKind.nitro: targetSprite = _nitroSprite; break;
    case TrackHazardKind.tofu:  targetSprite = _tofuSprite; break;
  }

  if (targetSprite != null) {
    final double visualSize = hazard.radius * 2.2;
    final Vector2 drawSize = Vector2(visualSize, visualSize);
    
    // 取得當前攝影機角度
    final double camAngle = cameraAngleProvider();

    // 1. 儲存畫布狀態
    canvas.save();

    // 2. 移動到道具的物理座標位置
    canvas.translate(hazard.position.x, hazard.position.y);

    // 3. 旋轉畫布 (反向旋轉攝影機角度，讓圖片永遠垂直於螢幕)
    // 如果你希望道具跟著路面轉動，就不要加這行；
    // 如果要 Billboard 效果 (道具永遠正對玩家)，就使用 -camAngle
    canvas.rotate(camAngle);

    // 4. 繪製圖片 (注意：因為已經 translate 過了，所以座標要設為中心偏移)
    final paint = hazard.consumed 
        ? (Paint()..color = Colors.white.withValues(alpha: (hazard.fadeTimer / 0.4).clamp(0, 1)))
        : null;

    targetSprite.render(
      canvas,
      position: Vector2(-visualSize / 2, -visualSize / 2),
      size: drawSize,
      overridePaint: paint,
    );

    // 5. 恢復畫布狀態
    canvas.restore();
  }
}

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    double worldOffsetY,
  ) {
    const double dashWidth = 2.0;
    const double dashSpace = 2.0;
    final double totalPattern = dashWidth + dashSpace;

    // 將虛線相位與世界座標（Y）綁定，避免因為路段動態增減導致虛線跳動
    final phase = (totalPattern - (worldOffsetY % totalPattern)) % totalPattern;

    for (final metric in path.computeMetrics()) {
      var distance = phase;
      while (distance < metric.length) {
        final subPath = metric.extractPath(distance, distance + dashWidth);
        canvas.drawPath(subPath, paint);
        distance += totalPattern;
      }
    }
  }

  void _renderWindParticles(
    Canvas canvas, {
    required Vector2 center,
    required double windStrength,
  }) {
    final visualStrength = windStrength.abs();
    if (visualStrength < 0.2) {
      return;
    }

    final direction = windStrength.sign == 0 ? 1.0 : windStrength.sign;
    final particleCount = (8 + visualStrength * 4).clamp(8, 20).toInt();
    for (var i = 0; i < particleCount; i++) {
      final phaseX = _positiveMod((_windTime * 7 * direction) + i * 2.4, 24);
      final phaseY = _positiveMod(_windTime * 9 + i * 3.1, 30);
      final x = center.x - 12 + phaseX;
      final y = center.y - 15 + phaseY + math.sin(_windTime * 2 + i) * 0.7;
      final streakLength = 0.8 + visualStrength * 1.2;

      canvas.drawLine(
        Offset(x, y),
        Offset(x + streakLength * direction, y),
        _windParticlePaint,
      );
    }
  }

  
}

double _positiveMod(double value, double mod) {
  final result = value % mod;
  return result < 0 ? result + mod : result;
}
