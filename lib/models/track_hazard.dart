import 'package:flame_forge2d/flame_forge2d.dart';

/// 障礙物類型列舉
enum TrackHazardKind {
  block, // 消波塊
  nitro, // 氮氣補給
  tofu,  // 豆腐回血
}

/// 表示道路上的障礙物或道具
class TrackHazard {
  TrackHazard({
    required this.position,
    required this.kind,
    required this.radius,
  });

  final Vector2 position;
  final TrackHazardKind kind;
  final double radius;
  bool consumed = false;
  double fadeTimer = 0;
}
