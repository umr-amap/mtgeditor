import 'package:backend_mtg/backend_mtg.dart';
import 'package:material_ui/material_ui.dart';

class TopologyPainter extends CustomPainter {
  final List<MTGNode> nodes;
  final Map<String, Offset> positions;
  final String? selectedRelationChildId;

  const TopologyPainter({
    required this.nodes,
    required this.positions,
    this.selectedRelationChildId,
  });

  MTGNode? relationAt(Offset position, {double tolerance = 12}) {
    for (final node in nodes) {
      final id = node.getId();
      final parentId = node.getParent()?.getId();
      if (id == null || parentId == null) continue;

      final start = positions[parentId];
      final end = positions[id];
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

  @override
  void paint(Canvas canvas, Size size) {
    for (final node in nodes) {
      final parent = node.getParent();
      final id = node.getId();
      final parentId = parent?.getId();
      if (id == null || parentId == null) continue;

      final start = positions[parentId];
      final end = positions[id];
      if (start == null || end == null) continue;

      final selected = id == selectedRelationChildId;
      final relationPaint = Paint()
        ..color = selected ? const Color(0xFFEF2929) : const Color(0xFF222222)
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
      oldDelegate.selectedRelationChildId != selectedRelationChildId;
}
