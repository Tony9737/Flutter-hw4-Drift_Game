import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../models/track_hazard.dart';

/// 繼承 BodyComponent，負責車輛的物理模擬與 PNG 貼圖渲染
class CarBody extends BodyComponent {
  CarBody({
    required this.size,
    required this.initialPosition,
    required this.bodyColor,
    this.onReady,
    this.onHitObstacle,
    this.onCollectNitro,
  });

  final Vector2 size;
  final Vector2 initialPosition;
  final Color bodyColor;
  final void Function()? onReady;
  final void Function(TrackHazard hazard)? onHitObstacle;
  final void Function(TrackHazard hazard)? onCollectNitro;

  double _distanceBonus = 0;

  double get distanceBonus => _distanceBonus;
  double get collisionRadius => size.x * 0.75;
  
  // PNG 貼圖對象
  Sprite? _sprite;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // 根據 main.dart 傳入的顏色載入對應的資產
    final String assetPath = _getCarAssetPath(bodyColor);
    
    // 預載入 Sprite
    _sprite = await game.loadSprite(assetPath);
    
    onReady?.call();
  }

  String _getCarAssetPath(Color color) {
    // 比對顏色數值來決定路徑 (需與 main.dart 中的顏色一致)
    final int value = color.hashCode;
    if (value == 0xFFF5F7FA) return 'car/white.png';
    if (value == 0xFFFF6B6B) return 'car/red.png';
    if (value == 0xFF7EE7FF) return 'car/cyan.png';
    if (value == 0xFF95D5B2) return 'car/green.png';
    return 'car/white.png'; // 預設白色
  }

  /// 每一幀更新車輛物理狀態
  void step({
    required double dt,
    required double steeringInput,
    required bool nitroActive,
    required double baseSpeed,
    required bool drifting,
  }) {
    if (!body.isActive) return;

    final forward = Vector2(math.sin(body.angle), -math.cos(body.angle));
    final right = Vector2(-forward.y, forward.x);
    final velocity = body.linearVelocity;
    
    // 1. 驅動力 (維持原本的強勁推力 30)
    final targetSpeed = nitroActive ? baseSpeed + 2.8 : baseSpeed;
    final desiredForwardSpeed = targetSpeed + (steeringInput.abs() * 0.8);
    final forwardSpeed = velocity.dot(forward);
    final sideSpeed = velocity.dot(right);

    final driveForce = forward * (desiredForwardSpeed - forwardSpeed) * 30;
    body.applyForce(driveForce);

    // 2. 側向抓地力 (改回原本穩定的 applyForce 邏輯)
    final gripForce = right * (-sideSpeed * 12);
    body.applyForce(gripForce);
    
    // 阻力
    body.applyForce(forward * (-forwardSpeed * 0.9));

    // 3. 轉向
    const turnSensitivity = 3.4;
    body.angularVelocity = steeringInput * turnSensitivity * (0.7 + forwardSpeed.abs() * 0.03);

    // 4. 恢復分數獎勵邏輯 (修正 test.dart 漏掉的部分)
    if (drifting) {
      _distanceBonus += sideSpeed.abs() * dt * 1.3;
    }
  }

  /// 判斷是否處於甩尾狀態 (用於 SkidMarkRenderer)
  bool isDrifting(double steeringInput) {
    if (!body.isActive) return false;
    final forward = Vector2(math.sin(body.angle), -math.cos(body.angle));
    final right = Vector2(-forward.y, forward.x);
    final velocity = body.linearVelocity;
    final speed = velocity.length;
    final lateralSlip = velocity.dot(right).abs();
    final angular = body.angularVelocity.abs();

    // 回歸原本的判定標準：速度 > 4.2 且 (側滑夠大 或 轉向夠狠)
    return speed > 4.2 && 
           (lateralSlip > 1.0 || (steeringInput.abs() > 0.55 && angular > 0.8));
  }

  @override
  void render(Canvas canvas) {
    // 如果貼圖尚未載入，不進行渲染
    if (_sprite == null) return;

    // BodyComponent 的 canvas 座標中心就在 Body 的中心點
    // 我們需要將 Sprite 繪製在中心 (向左上偏移半個尺寸)
    _sprite!.render(
      canvas,
      position: Vector2(-size.x / 2, -size.y / 2),
      size: size,
    );
  }

  @override
  Body createBody() {
    final bodyDef = BodyDef(
      type: BodyType.dynamic,
      position: initialPosition,
      linearDamping: 0.8,
      angularDamping: 4.5,
    );

    final carBody = world.createBody(bodyDef);

    final shape = PolygonShape()..setAsBox(size.x / 2, size.y / 2, Vector2.zero(), 0);
    final fixtureDef = FixtureDef(shape)
      ..density = 1.0
      ..friction = 0.3
      ..restitution = 0.1;

    carBody.createFixture(fixtureDef);
    return carBody;
  }

  /// 重置車輛位置與物理狀態
  void reset({required Vector2 position}) {
    body.setTransform(position, 0);
    body.linearVelocity = Vector2.zero();
    body.angularVelocity = 0;
    _distanceBonus = 0;
  }
}