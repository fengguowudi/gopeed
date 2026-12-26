import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:screen_retriever/screen_retriever.dart';

// nativeapi returns both window bounds and work areas in the same logical
// desktop coordinates, including mixed-DPI monitors left of the primary.
Rect fitWindowHeight(
  Rect current, {
  required double preferredHeight,
  required double minimumHeight,
}) {
  Rect? workArea;
  var largestOverlap = -1.0;
  var nearestDistance = double.infinity;
  for (final area in displayWorkAreas()) {
    if (area.isEmpty) continue;
    final intersection = current.intersect(area);
    final overlap = intersection.isEmpty ? 0.0 : intersection.width * intersection.height;
    final center = current.center;
    final distance = (center - Offset(center.dx.clamp(area.left, area.right), center.dy.clamp(area.top, area.bottom)))
        .distanceSquared;
    if (overlap > largestOverlap || (overlap == largestOverlap && distance < nearestDistance)) {
      largestOverlap = overlap;
      nearestDistance = distance;
      workArea = area;
    }
  }
  if (workArea == null) return current.topLeft & Size(current.width, preferredHeight);

  final minHeight = math.min(minimumHeight, workArea.height);
  final top = current.top.clamp(workArea.top, workArea.bottom - minHeight);
  final height = math.max(1.0, math.min(preferredHeight, (workArea.bottom - top).floorToDouble()));
  return Rect.fromLTWH(current.left, top, current.width, height);
}

@visibleForTesting
List<Rect> Function() displayWorkAreas = _displayWorkAreas;

List<Rect> _displayWorkAreas() {
  try {
    final displays = DisplayManager.instance.getAll();
    try {
      return [for (final display in displays) display.workArea.toRect()];
    } finally {
      for (final display in displays) {
        display.dispose();
      }
    }
  } on Exception {
    return const [];
  }
}
