import 'package:flutter/material.dart';

/// 自定義 Slider 軌道，讓顏色從中心點 (0.0) 向外擴散
class CenterOutSliderTrackShape extends RoundedRectSliderTrackShape {
  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    if (sliderTheme.trackHeight == null || sliderTheme.trackHeight! <= 0) {
      return;
    }

    // 取得基礎軌道矩形
    final Rect trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    // 設定畫筆：非活動區域顏色 (底色)
    final Paint inactivePaint = Paint()
      ..color = sliderTheme.inactiveTrackColor!
      ..style = PaintingStyle.fill;

    // 設定畫筆：活動區域顏色 (填滿色)
    final Paint activePaint = Paint()
      ..color = sliderTheme.activeTrackColor!
      ..style = PaintingStyle.fill;

    // 1. 畫出完整的底色軌道
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, Radius.circular(trackRect.height / 2)),
      inactivePaint,
    );

    // 2. 計算中心點座標
    final double centerPoint = trackRect.left + (trackRect.width / 2);
    
    // 3. 畫出從中心到觸碰位置的活動區域
    final Rect activeRect = Rect.fromLTRB(
      thumbCenter.dx < centerPoint ? thumbCenter.dx : centerPoint,
      trackRect.top - (additionalActiveTrackHeight / 2),
      thumbCenter.dx > centerPoint ? thumbCenter.dx : centerPoint,
      trackRect.bottom + (additionalActiveTrackHeight / 2),
    );

    context.canvas.drawRRect(
      RRect.fromRectAndRadius(activeRect, Radius.circular(trackRect.height / 2)),
      activePaint,
    );
  }
}