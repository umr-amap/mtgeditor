import 'dart:ui';

import 'package:backend_mtg/backend_mtg.dart';
import 'package:flutter/foundation.dart';

class TopologyController extends ChangeNotifier {
  static const double nodeWidth = 76;
  static const double nodeHeight = 76;
  static const double horizontalMargin = 100;
  static const double verticalMargin = 104;
  static const double canvasPadding = 140;
  static const double minimumCanvasWidth = 3000;
  static const double minimumCanvasHeight = 3000;

  final MTGTree tree;
  String? selectedNodeInternalId;
  String? selectedRelationChildInternalId;
  int nodeRevision = 0;
  final Map<String, Offset> positions = {};

  TopologyController({required this.tree});

  List<MTGNode> get nodes {
    final result = <MTGNode>[];
    void visit(MTGNode node) {
      result.add(node);
      for (final child in node.getDescendants() ?? <MTGNode>[]) {
        visit(child);
      }
    }

    final root = tree.getRoot();
    if (root != null) visit(root);
    return result;
  }

  MTGNode? get selectedNode {
    final internalId = selectedNodeInternalId;
    if (internalId == null) return null;

    for (final node in nodes) {
      if (node.getInternalId() == internalId) return node;
    }
    return null;
  }

  MTGNode? get selectedRelationChild {
    final internalId = selectedRelationChildInternalId;
    if (internalId == null) return null;

    for (final node in nodes) {
      if (node.getInternalId() == internalId && node.getParent() != null) {
        return node;
      }
    }
    return null;
  }

  double get canvasWidth {
    final root = tree.getRoot();
    if (root == null) return minimumCanvasWidth;
    return (_subtreeWidth(root) + canvasPadding * 2).clamp(
      minimumCanvasWidth,
      double.infinity,
    );
  }

  double get canvasHeight {
    final root = tree.getRoot();
    if (root == null) return minimumCanvasHeight;
    return (canvasPadding * 2 +
            (_maxDepth(root) + 1) * (nodeHeight + verticalMargin))
        .clamp(minimumCanvasHeight, double.infinity);
  }

  void layoutNodes({Offset? origin}) {
    positions.clear();
    final root = tree.getRoot();
    if (root == null) return;

    final verticalStep = nodeHeight + verticalMargin;
    final layoutOrigin =
        origin ??
        Offset(
          canvasPadding + _subtreeWidth(root) / 2,
          canvasPadding + _maxDepth(root) * verticalStep,
        );

    double place(MTGNode node, int depth, double left) {
      final children = node.getDescendants() ?? <MTGNode>[];
      final subtreeWidth = _subtreeWidth(node);
      final childrenWidth = children.isEmpty
          ? 0
          : children.fold<double>(
                  0,
                  (total, child) => total + _subtreeWidth(child),
                ) +
                horizontalMargin * (children.length - 1);
      final childrenLeft = left + (subtreeWidth - childrenWidth) / 2;

      var childLeft = childrenLeft;
      for (final child in children) {
        final childWidth = _subtreeWidth(child);
        place(child, depth + 1, childLeft);
        childLeft += childWidth + horizontalMargin;
      }

      final internalId = node.getInternalId();
      if (internalId.isNotEmpty) {
        positions[internalId] = Offset(
          left + (subtreeWidth - nodeWidth) / 2,
          layoutOrigin.dy - depth * verticalStep,
        );
      }
      return subtreeWidth;
    }

    place(root, 0, layoutOrigin.dx - _subtreeWidth(root) / 2);
  }

  int _maxDepth(MTGNode node) {
    final children = node.getDescendants() ?? <MTGNode>[];
    if (children.isEmpty) return 0;
    return 1 + children.map(_maxDepth).reduce((a, b) => a > b ? a : b);
  }

  double _subtreeWidth(MTGNode node) {
    final children = node.getDescendants() ?? <MTGNode>[];
    if (children.isEmpty) return nodeWidth;

    final childrenWidth =
        children.fold<double>(
          0,
          (total, child) => total + _subtreeWidth(child),
        ) +
        horizontalMargin * (children.length - 1);
    return childrenWidth > nodeWidth ? childrenWidth : nodeWidth;
  }

  void selectNode(MTGNode? node) {
    selectedNodeInternalId = node?.getInternalId();
    selectedRelationChildInternalId = null;
    notifyListeners();
  }

  void selectRelation(MTGNode? child) {
    selectedNodeInternalId = null;
    selectedRelationChildInternalId = child != null && child.getParent() != null
        ? child.getInternalId()
        : null;
    notifyListeners();
  }

  bool setRelationType({required MTGNode child, required String connexion}) {
    if ((connexion != '<' && connexion != '+' && connexion != '/') ||
        child.getParent() == null ||
        !nodes.any((node) => identical(node, child))) {
      return false;
    }

    child.setConnexion(connexion);
    selectedNodeInternalId = null;
    selectedRelationChildInternalId = child.getInternalId();
    notifyListeners();
    return true;
  }

  bool addMiddleNode({
    required MTGNode node,
    required MTGNode parent,
    required MTGNode child,
    required String parentConnexion,
    required String childConnexion,
  }) {
    final id = node.getId();
    if (id == null ||
        id.isEmpty ||
        nodes.any((existingNode) => existingNode.getId() == id) ||
        (parentConnexion != '<' &&
            parentConnexion != '+' &&
            parentConnexion != '/') ||
        (childConnexion != '<' &&
            childConnexion != '+' &&
            childConnexion != '/') ||
        !identical(child.getParent(), parent) ||
        !nodes.any((existingNode) => identical(existingNode, parent)) ||
        !nodes.any((existingNode) => identical(existingNode, child))) {
      return false;
    }

    tree.addMiddleNode(parent, child, node);
    node.setConnexion(parentConnexion);
    child.setConnexion(childConnexion);
    selectedNodeInternalId = node.getInternalId();
    selectedRelationChildInternalId = null;
    layoutNodes();
    notifyListeners();
    return true;
  }

  void moveNode(MTGNode node, Offset position) {
    final internalId = node.getInternalId();
    positions[internalId] = _keepInsideCanvas(position);
    _ensureNoCollisions();
    notifyListeners();
  }

  void _ensureNoCollisions() {
    final placed = <String, Offset>{};
    for (final node in nodes) {
      final internalId = node.getInternalId();
      final current = positions[internalId];
      if (current == null) continue;

      var candidate = current;
      for (final previous in placed.values) {
        final overlaps =
            candidate.dx < previous.dx + nodeWidth &&
            candidate.dx + nodeWidth > previous.dx &&
            candidate.dy < previous.dy + nodeHeight &&
            candidate.dy + nodeHeight > previous.dy;
        if (overlaps) {
          candidate = Offset(
            previous.dx + nodeWidth + horizontalMargin,
            candidate.dy,
          );
        }
      }
      positions[internalId] = _keepInsideCanvas(candidate);
      placed[internalId] = positions[internalId]!;
    }
  }

  Offset _keepInsideCanvas(Offset position) {
    return Offset(
      position.dx.clamp(canvasPadding, canvasWidth - canvasPadding - nodeWidth),
      position.dy.clamp(
        canvasPadding,
        canvasHeight - canvasPadding - nodeHeight,
      ),
    );
  }

  bool addNode({required MTGNode node, MTGNode? parent, String? connexion}) {
    final id = node.getId();
    if (id == null) {
      return false;
    }
    if (parent == null && tree.getRoot() != null) {
      return false;
    }
    if (nodes.any((existingNode) => existingNode.getId() == id)) {
      return false;
    }

    tree.attachNode(node: node, parent: parent, connexion: connexion);

    layoutNodes();
    notifyListeners();
    return true;
  }

  bool updateNode({
    required MTGNode node,
    required String id,
    required String connexion,
    required Map<MTGAttribute, dynamic> attributes,
  }) {
    final oldId = node.getId();
    if (id.isEmpty ||
        (id != oldId &&
            nodes.any((existingNode) => existingNode.getId() == id))) {
      return false;
    }

    if (oldId != id) {
      node.setId(id);
    }

    node.setConnexion(connexion);
    node.replaceAttributes(attributes);
    nodeRevision++;
    layoutNodes();
    notifyListeners();
    return true;
  }

  void removeNode(MTGNode node) {
    final internalId = node.getInternalId();

    tree.supNode(node);

    positions.remove(internalId);

    if (selectedNodeInternalId == internalId) {
      selectedNodeInternalId = null;
    }
    if (selectedRelationChildInternalId == internalId) {
      selectedRelationChildInternalId = null;
    }

    layoutNodes();
    notifyListeners();
  }
}
