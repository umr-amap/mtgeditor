import 'package:material_ui/material_ui.dart';
import 'package:backend_mtg/backend_mtg.dart';

import '../controllers/topology_controller.dart';
import '../painters/topology_painter.dart';
import 'node_widget.dart';

class TopologyCanvas extends StatelessWidget {
  final TopologyController controller;
  final ValueChanged<MTGNode> onNodeTap;
  final ValueChanged<MTGNode> onRelationTap;

  const TopologyCanvas({
    super.key,
    required this.controller,
    required this.onNodeTap,
    required this.onRelationTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final nodes = controller.nodes;
        return InteractiveViewer(
          constrained: false,
          boundaryMargin: const EdgeInsets.all(500),
          minScale: 0.35,
          maxScale: 2.5,
          child: SizedBox(
            width: controller.canvasWidth,
            height: controller.canvasHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Builder(
                    builder: (context) {
                      final painter = TopologyPainter(
                        nodes: nodes,
                        positions: controller.positions,
                        selectedRelationChildId:
                            controller.selectedRelationChildId,
                      );
                      return GestureDetector(
                        behavior: HitTestBehavior.deferToChild,
                        onTapDown: (details) {
                          final relation = painter.relationAt(
                            details.localPosition,
                          );
                          if (relation != null) onRelationTap(relation);
                        },
                        child: CustomPaint(painter: painter),
                      );
                    },
                  ),
                ),
                for (final child in nodes)
                  if (child.getParent()?.getId() case final parentId?)
                    if (child.getId() case final childId?)
                      if (controller.positions[parentId]
                          case final parentPosition?)
                        if (controller.positions[childId]
                            case final childPosition?)
                          Positioned(
                            left: childPosition.dx + 45,
                            top:
                                (parentPosition.dy + childPosition.dy + 76) /
                                    2 -
                                18,
                            child: Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => onRelationTap(child),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    child.getConnexion() ?? '',
                                    style: TextStyle(
                                      color:
                                          controller.selectedRelationChildId ==
                                              childId
                                          ? const Color(0xFFEF2929)
                                          : const Color(0xFF475467),
                                      fontSize: 12,
                                      fontWeight:
                                          controller.selectedRelationChildId ==
                                              childId
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                for (final node in nodes)
                  if (node.getId() != null)
                    if (controller.positions[node.getId()] case final position?)
                      Positioned(
                        left: position.dx,
                        top: position.dy,
                        child: NodeWidget(
                          node: node,
                          selected: controller.selectedNodeId == node.getId(),
                          onTap: () => onNodeTap(node),
                        ),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}
