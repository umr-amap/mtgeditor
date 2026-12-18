import 'package:backend_mtg/backend_mtg.dart';
import 'package:material_ui/material_ui.dart';

class TopologyPainter extends CustomPainter {
  final List<MTGNode> nodes;
  final Map<String, Offset> positions;
  final String? selectedRelationChildInternalId;

  const TopologyPainter({
    required this.nodes,
    required this.positions,
    this.selectedRelationChildInternalId,
  });

  MTGNode? relationAt(Offset position, {double tolerance = 12}) {
    for (final node in nodes) {
      final internalId = node.getInternalId();
      final parentInternalId = node.getParent()?.getInternalId();
      if (parentInternalId == null) continue;

      final start = positions[parentInternalId];
      final end = positions[internalId];
      if (start == null || end == null) continue;

      final path = _relationPath(start, end);
      for (final metric in path.computeMetrics()) {
        for (var distance = 0.0; distance <= metric.length; distance += 4) {
          final point = metric.getTangentForOffset(distance)?.position;
          if (point != null && (point - position).distance <= tolerance) {
            return node;
          }
        }
        final endpoint = metric.getTangentForOffset(metric.length)?.position;
        if (endpoint != null && (endpoint - position).distance <= tolerance) {
          return node;
        }
      }
    }
    return null;
  }

  @override
  bool hitTest(Offset position) => relationAt(position) != null;

  Map<MTGNode, Color> get nodeColors {
    final decompositionColors = _decompositionColors;
    final colors = Map<MTGNode, Color>.identity();
    for (final node in nodes) {
      colors[node] = _colorForRelation(node, decompositionColors);
    }
    return colors;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final colors = nodeColors;
    for (final node in nodes) {
      final parent = node.getParent();
      final internalId = node.getInternalId();
      final parentInternalId = parent?.getInternalId();
      if (parentInternalId == null) continue;

      final start = positions[parentInternalId];
      final end = positions[internalId];
      if (start == null || end == null) continue;

      final selected = internalId == selectedRelationChildInternalId;
      final relationPaint = Paint()
        ..color = selected
            ? const Color(0xFFEF2929)
            : colors[node] ?? const Color(0xFF222222)
        ..strokeWidth = selected ? 3.5 : 2.5
        ..style = PaintingStyle.stroke;
      final startPoint = start + const Offset(38, 0);
      final endPoint = end + const Offset(38, 76);
      final path = _relationPath(start, end);
      canvas.drawPath(path, relationPaint);

      final direction = (endPoint - startPoint);
      final length = direction.distance;
      if (length > 0) {
        final unit = direction / length;
        final arrowBase = endPoint - unit * 8;
        final perpendicular = Offset(-unit.dy, unit.dx) * 5;
        canvas.drawLine(arrowBase + perpendicular, endPoint, relationPaint);
        canvas.drawLine(arrowBase - perpendicular, endPoint, relationPaint);
      }
    }
  }

  Map<MTGNode, Color> get _decompositionColors {
    final colors = Map<MTGNode, Color>.identity();
    var decompositionIndex = 0;
    for (final node in nodes) {
      if (node.getConnexion() == '/') {
        colors[node] = _decompositionColor(decompositionIndex++);
      }
    }
    return colors;
  }

  Color _colorForRelation(
    MTGNode node,
    Map<MTGNode, Color> decompositionColors,
  ) {
    MTGNode? current = node;
    while (current != null && current.getConnexion() != '/') {
      current = current.getParent();
    }

    return current == null
        ? const Color(0xFF222222)
        : decompositionColors[current] ?? const Color(0xFF222222);
  }

  Color _decompositionColor(int index) {
    const hueStep = 137.508;
    var hue = (55 + index * hueStep) % 360;
    while (hue < 20 || hue > 340) {
      hue = (hue + hueStep) % 360;
    }
    return HSVColor.fromAHSV(1, hue, 0.72, 0.78).toColor();
  }

  Path _relationPath(Offset start, Offset end) {
    final startPoint = start + const Offset(38, 0);
    final endPoint = end + const Offset(38, 76);
    final middleY = (startPoint.dy + endPoint.dy) / 2;
    return Path()
      ..moveTo(startPoint.dx, startPoint.dy)
      ..cubicTo(
        startPoint.dx,
        middleY,
        endPoint.dx,
        middleY,
        endPoint.dx,
        endPoint.dy,
      );
  }

  @override
  bool shouldRepaint(covariant TopologyPainter oldDelegate) =>
      oldDelegate.nodes != nodes ||
      oldDelegate.positions != positions ||
      oldDelegate.selectedRelationChildInternalId !=
          selectedRelationChildInternalId;
}
