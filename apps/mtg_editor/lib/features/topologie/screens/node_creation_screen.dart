import 'package:backend_mtg/backend_mtg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';

import '../widgets/dropdown_button_type.dart';

class NodeCreationResult {
  final String id;
  final String connexion;
  final String? childConnexion;
  final Map<MTGAttribute, dynamic>? attributes;
  final String? typeName;

  const NodeCreationResult({
    required this.id,
    required this.connexion,
    this.childConnexion,
    this.attributes,
    this.typeName,
  });
}

class NodeCreationScreen extends StatefulWidget {
  final String parentId;
  final String? childId;
  final Set<String> existingIds;
  final List<ScaleNodeTypeDefinition> nodeTypes;
  final List<ScalePropertyDefinition> scaleProperties;

  const NodeCreationScreen({
    super.key,
    required this.parentId,
    this.childId,
    required this.existingIds,
    this.nodeTypes = const [],
    this.scaleProperties = const [],
  });

  @override
  State<NodeCreationScreen> createState() => _NodeCreationScreenState();
}

class _NodeCreationScreenState extends State<NodeCreationScreen> {
  final _idController = TextEditingController();
  final _attributeNameController = TextEditingController();
  String _connexion = '<';
  String _childConnexion = '<';
  String _currentType = typeList.first;
  final Map<MTGAttribute, TextEditingController> _currentAttributes = {};
  final Set<MTGAttribute> _requiredAttributes = {};
  String? _nodeTypeName;
  String? _requiredError;

  final Map<String, String> _mapLabelText = {
    'Entier': "Exemple : 10",
    'String': "Exemple : Nouveau",
    'Decimal': "Exemple : 10.5",
    'Date': "01/01/2026",
    'Bool': "True",
  };
  String? get _idError {
    final id = _idController.text.trim();
    if (id.isEmpty) return 'Saisissez un identifiant.';
    if (widget.existingIds.contains(id)) return 'Cet identifiant existe déjà.';
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.nodeTypes.isNotEmpty) {
      _selectNodeType(widget.nodeTypes.first, notify: false);
    } else {
      _selectNodeType(null, notify: false);
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _attributeNameController.dispose();

    for (final controller in _currentAttributes.values) {
      controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.childId == null ? 'Ajouter un nœud' : 'Insérer un nœud',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            widget.childId == null
                ? 'Nouveau nœud depuis ${widget.parentId}'
                : 'Nouveau nœud entre ${widget.parentId} et ${widget.childId}',
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _idController,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Identifiant',
              border: OutlineInputBorder(),
              errorText: _idError,
            ),
          ),
          for (var index = 0; index < _currentAttributes.length; index++) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _currentAttributes.values.elementAt(index),
                    decoration: InputDecoration(
                      labelText: _attributeLabel(
                        _currentAttributes.keys.elementAt(index),
                      ),
                      hintText:
                          _mapLabelText[_currentAttributes.keys
                              .elementAt(index)
                              .typeLabel],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (!_requiredAttributes.contains(
                  _currentAttributes.keys.elementAt(index),
                ))
                  IconButton(
                    tooltip: 'Supprimer l’attribut',
                    onPressed: () {
                      setState(() {
                        final attribute = _currentAttributes.keys.elementAt(
                          index,
                        );
                        _currentAttributes.remove(attribute)?.dispose();
                      });
                    },
                    icon: const Icon(Icons.delete_forever),
                  ),
              ],
            ),
          ],
          if (widget.nodeTypes.isNotEmpty) ...[
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _nodeTypeName,
              decoration: const InputDecoration(
                labelText: 'Type de nœud',
                border: OutlineInputBorder(),
              ),
              items: widget.nodeTypes
                  .map(
                    (type) => DropdownMenuItem(
                      value: type.name,
                      child: Text(type.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                final type = widget.nodeTypes.firstWhere(
                  (item) => item.name == value,
                );
                setState(() => _selectNodeType(type, notify: false));
              },
            ),
          ],
          if (_requiredError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _requiredError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 20),
          TextField(
            controller: _attributeNameController,
            decoration: const InputDecoration(
              labelText: "Nom de l'attribut",
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _addAttribute(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _addAttribute,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un attribut'),
              ),
              Padding(
                padding: const EdgeInsets.all(25),
                child: DropdownButtonType(
                  onChanged: (value) {
                    setState(() => _currentType = value);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          if (widget.childId != null) ...[
            const Text('Relation avec le parent'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '<', label: Text('Prolonger <')),
                ButtonSegment(value: '+', label: Text('Ramifier +')),
              ],
              selected: {_connexion},
              onSelectionChanged: (value) =>
                  setState(() => _connexion = value.first),
            ),
            const SizedBox(height: 12),
            const Text('Relation avec le nœud enfant'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '<', label: Text('Prolonger <')),
                ButtonSegment(value: '+', label: Text('Ramifier +')),
              ],
              selected: {_childConnexion},
              onSelectionChanged: (value) =>
                  setState(() => _childConnexion = value.first),
            ),
          ] else
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '<', label: Text('Prolonger <')),
                ButtonSegment(value: '+', label: Text('Ramifier +')),
              ],
              selected: {_connexion},
              onSelectionChanged: (value) =>
                  setState(() => _connexion = value.first),
            ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: _idError == null ? _createNode : null,
            icon: const Icon(Icons.check),
            label: const Text('Créer le nœud'),
          ),
        ],
      ),
    );
  }

  void _createNode() {
    _requiredError = null;
    final attributes = <MTGAttribute, dynamic>{};
    for (final entry in _currentAttributes.entries) {
      final value = entry.value.text.trim();
      if (_requiredAttributes.contains(entry.key) && value.isEmpty) {
        setState(
          () =>
              _requiredError = 'Renseignez toutes les propriétés obligatoires.',
        );
        return;
      }
      final parsedValue = _requiredAttributes.contains(entry.key)
          ? _parseRequiredValue(entry.key.getType(), value)
          : value;
      if (_requiredError != null) {
        setState(() {});
        return;
      }
      attributes[MTGAttribute(
            name: entry.key.getName(),
            type: entry.key.getType(),
          )] =
          parsedValue;
    }
    Navigator.pop(
      context,
      NodeCreationResult(
        id: _idController.text.trim(),
        connexion: _connexion,
        childConnexion: widget.childId == null ? null : _childConnexion,
        attributes: attributes,
        typeName: _nodeTypeName,
      ),
    );
  }

  dynamic _parseRequiredValue(MTGAttributeType? type, String value) {
    switch (type) {
      case MTGAttributeType.Int:
        final parsed = int.tryParse(value);
        if (parsed == null) {
          _requiredError = 'Saisissez un entier pour chaque propriété requise.';
          return null;
        }
        return parsed;
      case MTGAttributeType.double:
        final parsed = double.tryParse(value);
        if (parsed == null) {
          _requiredError =
              'Saisissez un nombre décimal pour chaque propriété requise.';
          return null;
        }
        return parsed;
      case MTGAttributeType.Bool:
        if (value.toLowerCase() != 'true' && value.toLowerCase() != 'false') {
          _requiredError =
              'Saisissez true ou false pour chaque propriété requise.';
          return null;
        }
        return value.toLowerCase() == 'true';
      case MTGAttributeType.Date:
        final parsed = _parseDate(value);
        if (parsed == null) {
          _requiredError =
              'Saisissez une date valide pour chaque propriété requise.';
        }
        return parsed;
      case MTGAttributeType.String:
      case null:
        return value;
    }
  }

  DateTime? _parseDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    final date = DateTime(year, month, day);
    return date.day == day && date.month == month ? date : null;
  }

  String _attributeLabel(MTGAttribute attribute) {
    final name = attribute.getName() ?? 'Propriété';
    return _requiredAttributes.contains(attribute) ? '$name *' : name;
  }

  void _selectNodeType(ScaleNodeTypeDefinition? type, {required bool notify}) {
    _replaceRequiredAttributes(type);
    if (notify && mounted) setState(() {});
  }

  void _replaceRequiredAttributes(ScaleNodeTypeDefinition? type) {
    for (final controller in _currentAttributes.values) {
      controller.dispose();
    }
    _currentAttributes.clear();
    _requiredAttributes.clear();
    _nodeTypeName = type?.name;
    final properties = [
      ...widget.scaleProperties,
      ...?type?.requiredProperties,
    ];
    for (final property in properties) {
      MTGAttribute? existing;
      for (final attribute in _currentAttributes.keys) {
        if (attribute.getName() == property.name &&
            attribute.getType() == property.type) {
          existing = attribute;
          break;
        }
      }
      final attribute =
          existing ?? MTGAttribute(name: property.name, type: property.type);
      _currentAttributes.putIfAbsent(attribute, () => TextEditingController());
      _requiredAttributes.add(attribute);
    }
  }

  void _addAttribute() {
    final attributeName = _attributeNameController.text.trim();
    if (attributeName.isEmpty ||
        _currentAttributes.keys.any(
          (attribute) =>
              attribute.getName()?.toLowerCase() == attributeName.toLowerCase(),
        )) {
      return;
    }

    setState(() {
      final attribute = MTGAttribute(
        name: attributeName,
        type: _attributeTypeFromLabel(_currentType),
      );
      _currentAttributes[attribute] = TextEditingController();
      _attributeNameController.clear();
    });
  }

  MTGAttributeType _attributeTypeFromLabel(String label) {
    switch (label) {
      case 'Entier':
        return MTGAttributeType.Int;
      case 'Decimal':
        return MTGAttributeType.double;
      case 'Date':
        return MTGAttributeType.Date;
      case 'Bool':
        return MTGAttributeType.Bool;
      case 'String':
      default:
        return MTGAttributeType.String;
    }
  }
}

extension on MTGAttribute {
  String get typeLabel {
    switch (type) {
      case MTGAttributeType.Int:
        return 'Entier';
      case MTGAttributeType.double:
        return 'Decimal';
      case MTGAttributeType.Date:
        return 'Date';
      case MTGAttributeType.Bool:
        return 'Bool';
      case MTGAttributeType.String:
      case null:
        return 'String';
    }
  }
}
