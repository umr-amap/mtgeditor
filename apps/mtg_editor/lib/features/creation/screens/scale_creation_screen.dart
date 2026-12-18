import 'package:backend_mtg/backend_mtg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';

class ScaleCreationScreen extends StatefulWidget {
  const ScaleCreationScreen({
    super.key,
    required this.database,
    this.templateId,
    this.templateName,
    this.definition,
  });

  final AppDatabase database;
  final int? templateId;
  final String? templateName;
  final MtgScaleDefinition? definition;

  @override
  State<ScaleCreationScreen> createState() => _ScaleCreationScreenState();
}

class _ScaleCreationScreenState extends State<ScaleCreationScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _scaleProperties = <_PropertyDraft>[];
  final _nodeTypes = <_NodeTypeDraft>[];
  late final TabController _tabController;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final definition = widget.definition;
    if (definition != null) {
      _nameController.text = definition.name;
      _scaleProperties.addAll(
        definition.requiredProperties.map(_PropertyDraft.fromDefinition),
      );
      _nodeTypes.addAll(
        definition.nodeTypes.map(_NodeTypeDraft.fromDefinition),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tabController.dispose();
    for (final property in _scaleProperties) {
      property.dispose();
    }
    for (final type in _nodeTypes) {
      type.dispose();
    }
    super.dispose();
  }

  void _addScaleProperty() {
    setState(() => _scaleProperties.add(_PropertyDraft()));
  }

  void _addNodeType() {
    setState(() => _nodeTypes.add(_NodeTypeDraft()));
  }

  String? _validate() {
    if (_nameController.text.trim().isEmpty) {
      return 'Le nom de l’échelle est obligatoire.';
    }

    final names = <String>{};
    for (final property in _scaleProperties) {
      final name = property.name.text.trim().toLowerCase();
      if (name.isEmpty) return 'Le nom de chaque propriété est obligatoire.';
      if (!names.add(name)) {
        return 'Les noms de propriétés doivent être uniques.';
      }
    }

    final typeNames = <String>{};
    for (final type in _nodeTypes) {
      final name = type.name.text.trim().toLowerCase();
      if (name.isEmpty) return 'Le nom de chaque type de nœud est obligatoire.';
      if (!typeNames.add(name)) {
        return 'Les noms de types de nœuds doivent être uniques.';
      }
      final propertyNames = <String>{};
      for (final property in type.properties) {
        final propertyName = property.name.text.trim().toLowerCase();
        if (propertyName.isEmpty) {
          return 'Le nom de chaque propriété de nœud est obligatoire.';
        }
        if (!propertyNames.add(propertyName)) {
          return 'Les propriétés d’un type de nœud doivent être uniques.';
        }
      }
    }
    return null;
  }

  Future<void> _save() async {
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    try {
      final definition = MtgScaleDefinition(
        id: widget.definition?.id,
        templateId: widget.definition == null
            ? widget.templateId
            : widget.definition!.templateId,
        name: _nameController.text.trim(),
        requiredProperties: _scaleProperties
            .map((property) => property.toDefinition())
            .toList(),
        nodeTypes: _nodeTypes
            .map(
              (type) => ScaleNodeTypeDefinition(
                name: type.name.text.trim(),
                requiredProperties: type.properties
                    .map((property) => property.toDefinition())
                    .toList(),
              ),
            )
            .toList(),
      );
      final id = await widget.database.saveScaleDefinition(definition);
      if (mounted) {
        Navigator.pop(context, id);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Impossible d’enregistrer l’échelle : $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scopeName = widget.definition == null
        ? widget.templateName
        : widget.definition!.templateId == null
        ? null
        : widget.templateName;
    final isEditing = widget.definition != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier l’échelle' : 'Ajouter une échelle'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom de l’échelle',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  scopeName == null
                      ? 'Portée : globale'
                      : 'Template : $scopeName',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Propriétés de l’échelle'),
              Tab(text: 'Types de nœuds'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildScaleProperties(), _buildNodeTypes()],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? 'Enregistrement…'
                        : isEditing
                        ? 'Enregistrer les modifications'
                        : 'Ajouter une échelle',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScaleProperties() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var index = 0; index < _scaleProperties.length; index++)
          _buildPropertyRow(
            _scaleProperties[index],
            onDelete: () => setState(() {
              _scaleProperties.removeAt(index).dispose();
            }),
          ),
        OutlinedButton.icon(
          onPressed: _addScaleProperty,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter propriété d’échelle'),
        ),
      ],
    );
  }

  Widget _buildNodeTypes() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var index = 0; index < _nodeTypes.length; index++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nodeTypes[index].name,
                          decoration: const InputDecoration(
                            labelText: 'Nom du type de nœud',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Supprimer le type de nœud',
                        onPressed: () => setState(() {
                          _nodeTypes.removeAt(index).dispose();
                        }),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  for (final property in _nodeTypes[index].properties)
                    _buildPropertyRow(
                      property,
                      onDelete: () => setState(() {
                        _nodeTypes[index].properties.remove(property);
                        property.dispose();
                      }),
                    ),
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _nodeTypes[index].properties.add(_PropertyDraft()),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter propriété de nœud'),
                  ),
                ],
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: _addNodeType,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter type de nœud'),
        ),
      ],
    );
  }

  Widget _buildPropertyRow(
    _PropertyDraft property, {
    required VoidCallback onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: property.name,
              decoration: const InputDecoration(
                labelText: 'Nom de la propriété',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: _typeLabel(property.type),
            items: const ['Entier', 'String', 'Decimal', 'Date', 'Bool']
                .map(
                  (label) => DropdownMenuItem(value: label, child: Text(label)),
                )
                .toList(),
            onChanged: (label) {
              if (label != null) {
                setState(() => property.type = _typeFromLabel(label));
              }
            },
          ),
          IconButton(
            tooltip: 'Supprimer la propriété',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  String _typeLabel(MTGAttributeType type) {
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
        return 'String';
    }
  }

  MTGAttributeType _typeFromLabel(String label) {
    switch (label) {
      case 'Entier':
        return MTGAttributeType.Int;
      case 'Decimal':
        return MTGAttributeType.double;
      case 'Date':
        return MTGAttributeType.Date;
      case 'Bool':
        return MTGAttributeType.Bool;
      default:
        return MTGAttributeType.String;
    }
  }
}

class _PropertyDraft {
  _PropertyDraft({String name = '', this.type = MTGAttributeType.String})
    : name = TextEditingController(text: name);

  factory _PropertyDraft.fromDefinition(ScalePropertyDefinition definition) =>
      _PropertyDraft(name: definition.name, type: definition.type);

  final TextEditingController name;
  MTGAttributeType type;

  ScalePropertyDefinition toDefinition() =>
      ScalePropertyDefinition(name: name.text.trim(), type: type);

  void dispose() => name.dispose();
}

class _NodeTypeDraft {
  _NodeTypeDraft({String name = '', List<ScalePropertyDefinition>? properties})
    : name = TextEditingController(text: name),
      properties =
          properties?.map(_PropertyDraft.fromDefinition).toList() ?? [];

  factory _NodeTypeDraft.fromDefinition(ScaleNodeTypeDefinition definition) =>
      _NodeTypeDraft(
        name: definition.name,
        properties: definition.requiredProperties,
      );

  final TextEditingController name;
  final List<_PropertyDraft> properties;

  void dispose() {
    name.dispose();
    for (final property in properties) {
      property.dispose();
    }
  }
}
