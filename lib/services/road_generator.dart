import 'dart:math' as math;
import 'package:flame_forge2d/flame_forge2d.dart';

import '../models/track_segment.dart';
import '../models/track_hazard.dart';

/// 負責演算法生成路段的邏輯
class RoadGenerator {
  RoadGenerator({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;
  final List<TrackSegment> segments = <TrackSegment>[];
  final List<TrackHazard> _queuedHazards = <TrackHazard>[];

  int _segmentsCreated = 0;
  int get segmentsCreated => _segmentsCreated;

  final double roadWidth = 14;
  final double segmentLength = 18;
  final double lookAheadDistance = 280;
  final double cleanupDistance = 140;

  double _heading = -math.pi / 2;
  double _difficulty = 1.0;
  double _obstacleFrequencyMultiplier = 1.0;

  void reset({
    double difficulty = 1.0,
    double obstacleFrequencyMultiplier = 1.0,
  }) {
    segments.clear();
    _queuedHazards.clear();
    _heading = -math.pi / 2;
    _difficulty = difficulty;
    _obstacleFrequencyMultiplier = obstacleFrequencyMultiplier;
    _segmentsCreated = 0; // 重置計數

    var start = Vector2.zero();
    for (var i = 0; i < 24; i++) {
      final batch = _createNextBatch(start);
      segments.add(batch.segment);
      _queuedHazards.addAll(batch.hazards);
      start = batch.segment.end.center.clone();
    }
  }

  void increaseDifficulty() {
    _difficulty = (_difficulty + 0.1).clamp(0.8, 2.6);
  }

  void ensureAhead(Vector2 referencePosition) {
    if (segments.isEmpty) {
      reset();
      return;
    }

    while (segments.last.end.center.y >
        referencePosition.y - lookAheadDistance) {
      final batch = _createNextBatch(segments.last.end.center);
      segments.add(batch.segment);
      _queuedHazards.addAll(batch.hazards);
    }

    while (segments.length > 10 &&
        segments[1].end.center.y > referencePosition.y + cleanupDistance) {
      segments.removeAt(0);
    }
  }

  List<TrackHazard> drainNewHazards() {
    if (_queuedHazards.isEmpty) {
      return <TrackHazard>[];
    }

    final result = List<TrackHazard>.of(_queuedHazards);
    _queuedHazards.clear();
    return result;
  }

  TrackProjection project(Vector2 position) {
    if (segments.isEmpty) {
      return TrackProjection(centerDistance: 0, lateralDistance: 0);
    }

    var segment = segments.first;
    for (final candidate in segments) {
      final projection = _projectOnto(candidate, position);
      segment = candidate;
      if (projection.alongDistance <= candidate.length + 1.5) {
        return projection;
      }
    }

    return _projectOnto(segment, position);
  }

  TrackBatch _createNextBatch(Vector2 startPoint) {
    _segmentsCreated++; // 增加計數
    final turnTension = (_difficulty - 1.0).clamp(0.0, 1.6);

    // 50 度約為 0.87 弧度
    // 讓難度越高，越有機會出現大角度彎道
    final double maxTurnAngle = 0.87;
    final majorTurn = (0.35 + turnTension * 0.32).clamp(0.35, maxTurnAngle);
    final minorTurn = (0.15 + turnTension * 0.15).clamp(0.15, 0.45);

    final turnRoll = _random.nextDouble();
    final turn = turnRoll < 0.25
        ? -majorTurn
        : turnRoll < 0.50
        ? majorTurn
        : turnRoll < 0.75
        ? -minorTurn
        : turnRoll < 0.95
        ? minorTurn
        : 0.0;
    _heading += turn;

    _heading = _heading.clamp(-math.pi * 0.92, -math.pi * 0.08);

    final direction = Vector2(math.cos(_heading), math.sin(_heading));
    final endPoint = startPoint + direction * segmentLength;
    final normal = Vector2(-direction.y, direction.x).normalized();
    final segment = TrackSegment(
      start: TrackNode(
        startPoint.clone(),
        direction.clone(),
        normal.clone(),
        roadWidth,
      ),
      end: TrackNode(
        endPoint.clone(),
        direction.clone(),
        normal.clone(),
        roadWidth,
      ),
      direction: direction,
      length: segmentLength,
    );

    final hazards = <TrackHazard>[];
    final blockChance =
        ((0.62 + turnTension * 0.16) * _obstacleFrequencyMultiplier).clamp(
          0.48,
          0.93,
        );

    // 定義一個輔助函式來檢查重疊
    bool isOverlapping(Vector2 pos, double radius) {
      for (final h in hazards) {
        if (pos.distanceTo(h.position) < (radius + h.radius + 1.5)) return true;
      }
      return false;
    }

    // 1. 生成消波塊 (增加分布範圍)
    if (_random.nextDouble() < blockChance) {
      final offset =
          (_random.nextDouble() * 2 - 1) * roadWidth * 0.38; // 從 0.22 提升到 0.38
      final t = 0.4 + _random.nextDouble() * 0.2;
      final pos = _lerpVector(startPoint, endPoint, t) + normal * offset;
      hazards.add(
        TrackHazard(position: pos, kind: TrackHazardKind.block, radius: 1.0),
      );
    }

    // 2. 生成氮氣或豆腐 (二選一)
    final itemRoll = _random.nextDouble();
    if (itemRoll < 0.35) {
      // 35% 機率生成道具
      final isTofu = _random.nextDouble() < 0.3; // 道具中 30% 是豆腐
      final kind = isTofu ? TrackHazardKind.tofu : TrackHazardKind.nitro;
      final radius = isTofu ? 0.6 : 0.72;

      // 嘗試尋找不重疊的位置 (最多嘗試 5 次)
      for (int i = 0; i < 5; i++) {
        final offset =
            (_random.nextDouble() * 2 - 1) * roadWidth * 0.42; // 更廣的分布
        final t = 0.2 + _random.nextDouble() * 0.6;
        final pos = _lerpVector(startPoint, endPoint, t) + normal * offset;

        if (!isOverlapping(pos, radius)) {
          hazards.add(TrackHazard(position: pos, kind: kind, radius: radius));
          break;
        }
      }
    }

    return TrackBatch(segment: segment, hazards: hazards);
  }

  TrackProjection _projectOnto(TrackSegment segment, Vector2 position) {
    final relative = position - segment.start.center;
    final alongDistance = relative.dot(segment.direction);
    final lateralDistance =
        (relative.x * segment.direction.y) - (relative.y * segment.direction.x);
    return TrackProjection(
      centerDistance: alongDistance,
      lateralDistance: lateralDistance.abs(),
      alongDistance: alongDistance,
    );
  }
}

Vector2 _lerpVector(Vector2 start, Vector2 end, double t) {
  return start + (end - start) * t;
}
