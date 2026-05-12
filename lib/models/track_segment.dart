import 'package:flame_forge2d/flame_forge2d.dart';
import 'track_hazard.dart';

/// 代表道路上一個點的數據結構（包含位置、方向、法線、寬度）
class TrackNode {
  TrackNode(this.center, this.direction, this.normal, this.width);

  final Vector2 center;
  final Vector2 direction;
  final Vector2 normal;
  final double width;

  Vector2 get left => center + normal * (width * 0.5);
  Vector2 get right => center - normal * (width * 0.5);
}

/// 代表道路上一個線段（由起點和終點組成）
class TrackSegment {
  TrackSegment({
    required this.start,
    required this.end,
    required this.direction,
    required this.length,
  });

  final TrackNode start;
  final TrackNode end;
  final Vector2 direction;
  final double length;
}

/// 表示一個位置在道路上的投影信息
class TrackProjection {
  TrackProjection({
    required this.centerDistance,
    required this.lateralDistance,
    double? alongDistance,
  }) : alongDistance = alongDistance ?? centerDistance;

  final double centerDistance;
  final double lateralDistance;
  final double alongDistance;
}

/// 用於儲存一個道路批次的數據（包含線段和障礙物）
class TrackBatch {
  TrackBatch({required this.segment, required this.hazards});

  final TrackSegment segment;
  final List<TrackHazard> hazards;
}
