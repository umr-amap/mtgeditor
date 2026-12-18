import 'package:material_ui/material_ui.dart';
import 'package:backend_mtg/backend_mtg.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';

import '../controllers/topology_controller.dart';
import '../widgets/node_details_sheet.dart';
import '../widgets/topology_canvas.dart';
import '../widgets/topology_toolbar.dart';
import 'node_creation_screen.dart';
import 'node_modification_screen.dart';

class TopologyScreen extends StatefulWidget {
  final MTGTree tree;
  final Future<void> Function()? onSave;
  final MtgScaleDefinition? scaleDefinition;

  const TopologyScreen({
    super.key,
    required this.tree,
    this.onSave,
    this.scaleDefinition,
  });

  @override
  State<TopologyScreen> createState() => _TopologyScreenState();
}

class _TopologyScreenState extends State<TopologyScreen> {
  late final TopologyController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TopologyController(tree: widget.tree);
    _seedPositions();
  }

  void _seedPositions() {
    _controller.layoutNodes();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCreationPage() async {
    final parent = _controller.selectedNode;
    if (parent == null) return;
    final result = await Navigator.push<NodeCreationResult>(
      context,
      MaterialPageRoute(
        builder: (_) => NodeCreationScreen(
          parentId: parent.getId() ?? 'Nœud',
          nodeTypes: widget.scaleDefinition?.nodeTypes ?? const [],
          scaleProperties:
              widget.scaleDefinition?.requiredProperties ?? const [],
          existingIds: _controller.nodes
              .map((node) => node.getId())
              .whereType<String>()
              .toSet(),
        ),
      ),
    );
    if (!mounted || result == null) return;
    final node = MTGNode(
      id: result.id,
      typeName: result.typeName,
      scale: parent.getScale(),
      attributes: result.attributes,
    );
    final added = _controller.addNode(
      node: node,
      parent: parent,
      connexion: result.connexion,
    );
    if (!added) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cet identifiant existe déjà.')),
        );
      }
      return;
    }
    _controller.selectNode(node);
  }

  Future<void> _openModificationPage() async {
    final node = _controller.selectedNode;
    if (node == null) return;
    final result = await Navigator.push<NodeModificationResult>(
      context,
      MaterialPageRoute(
        builder: (_) => NodeModificationScreen(
          node: node,
          nodeTypes: widget.scaleDefinition?.nodeTypes ?? const [],
          scaleProperties:
              widget.scaleDefinition?.requiredProperties ?? const [],
          existingIds: _controller.nodes
              .map((node) => node.getId())
              .whereType<String>()
              .toSet(),
        ),
      ),
    );
    if (!mounted || result == null) return;
    final updated = _controller.updateNode(
      node: node,
      id: result.id,
      connexion: result.connexion,
      attributes: result.attributes,
      typeName: result.typeName,
    );
    if (!updated && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cet identifiant existe déjà.')),
      );
    }
  }

  Future<void> _changeRelationType() async {
    final child = _controller.selectedRelationChild;
    if (child == null) return;

    var connexion = child.getConnexion() == '+' ? '+' : '<';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Type de la relation'),
          content: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: '<', label: Text('Prolonger <')),
              ButtonSegment(value: '+', label: Text('Ramifier +')),
            ],
            selected: {connexion},
            onSelectionChanged: (value) =>
                setDialogState(() => connexion = value.first),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, connexion),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    _controller.setRelationType(child: child, connexion: result);
  }

  Future<void> _saveTree() async {
    final onSave = widget.onSave;
    if (onSave == null) return;

    for (final node in _controller.nodes) {
      final missingProperty = _missingRequiredProperty(node);
      if (missingProperty == null) continue;

      _controller.selectNode(node);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'La propriété obligatoire « $missingProperty » est manquante ou invalide '
            'sur le nœud « ${node.getId() ?? 'Nœud'} ». Modifiez ce nœud avant d’enregistrer.',
          ),
        ),
      );
      return;
    }

    await onSave();
  }

  String? _missingRequiredProperty(MTGNode node) {
    final properties = [
      ...?widget.scaleDefinition?.requiredProperties,
      for (final type in widget.scaleDefinition?.nodeTypes ?? const [])
        if (type.name == node.getTypeName()) ...type.requiredProperties,
    ];
    final attributes = node.getAttributes() ?? const <MTGAttribute, dynamic>{};

    for (final property in properties) {
      dynamic value;
      for (final entry in attributes.entries) {
        if (entry.key.getName() == property.name &&
            entry.key.getType() == property.type) {
          value = entry.value;
          break;
        }
      }
      if (!_isValidRequiredValue(property.type, value)) {
        return property.name;
      }
    }
    return null;
  }

  bool _isValidRequiredValue(MTGAttributeType type, dynamic value) {
    if (value == null) return false;
    final normalized = value.toString().trim();
    if (normalized.isEmpty) return false;
    switch (type) {
      case MTGAttributeType.Int:
        return int.tryParse(normalized) != null;
      case MTGAttributeType.double:
        return double.tryParse(normalized) != null;
      case MTGAttributeType.Bool:
        return value is bool ||
            const ['true', 'false'].contains(normalized.toLowerCase());
      case MTGAttributeType.Date:
        if (value is DateTime || DateTime.tryParse(normalized) != null) {
          return true;
        }
        final parts = normalized.split('/');
        if (parts.length != 3) return false;
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day == null || month == null || year == null) return false;
        final date = DateTime(year, month, day);
        return date.day == day && date.month == month;
      case MTGAttributeType.String:
        return true;
    }
  }

  Future<void> _openMiddleNodeCreationPage() async {
    final child = _controller.selectedRelationChild;
    final parent = child?.getParent();
    if (child == null || parent == null) return;

    final result = await Navigator.push<NodeCreationResult>(
      context,
      MaterialPageRoute(
        builder: (_) => NodeCreationScreen(
          parentId: parent.getId() ?? 'Nœud',
          childId: child.getId() ?? 'Nœud',
          nodeTypes: widget.scaleDefinition?.nodeTypes ?? const [],
          scaleProperties:
              widget.scaleDefinition?.requiredProperties ?? const [],
          existingIds: _controller.nodes
              .map((node) => node.getId())
              .whereType<String>()
              .toSet(),
        ),
      ),
    );
    if (!mounted || result == null) return;
    final childConnexion = result.childConnexion;
    if (childConnexion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le type de la seconde relation manque.')),
      );
      return;
    }
    final node = MTGNode(
      id: result.id,
      typeName: result.typeName,
      scale: parent.getScale(),
      attributes: result.attributes,
    );
    final added = _controller.addMiddleNode(
      node: node,
      parent: parent,
      child: child,
      parentConnexion: result.connexion,
      childConnexion: childConnexion,
    );
    if (!added) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cet identifiant existe déjà.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rootId = widget.tree.getRoot()?.getId();
    if (rootId != null && !_controller.positions.containsKey(rootId)) {
      _controller.layoutNodes();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Topologie MTG')),
      body: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final selected = _controller.selectedNode;
                return Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: TopologyCanvas(
                              controller: _controller,
                              onNodeTap: _controller.selectNode,
                              onRelationTap: _controller.selectRelation,
                            ),
                          ),
                          if (selected != null)
                            Positioned.fill(
                              child: NodeDetailsPanel(
                                key: ValueKey(selected.getId()),
                                node: selected,
                                revision: _controller.nodeRevision,
                                onClose: () => _controller.selectNode(null),
                              ),
                            ),
                        ],
                      ),
                    ),
                    TopologyToolbar(
                      onAdd: _openCreationPage,
                      onEdit: _openModificationPage,
                      onDelete: selected == null
                          ? () {}
                          : () => _controller.removeNode(selected),
                      visible: selected != null,
                      relationSelected:
                          _controller.selectedRelationChild != null,
                      onChangeRelation: _changeRelationType,
                      onInsertNode: _openMiddleNodeCreationPage,
                    ),
                    if (widget.onSave != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _saveTree,
                            icon: const Icon(Icons.save),
                            label: const Text('Enregistrer la plante'),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
