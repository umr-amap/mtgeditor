import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';
import 'package:mtg_editor/features/creation/screens/scale_creation_screen.dart';

class ScaleManagementScreen extends StatefulWidget {
  const ScaleManagementScreen({
    super.key,
    required this.database,
    this.templateId,
    this.templateName,
  });

  final AppDatabase database;
  final int? templateId;
  final String? templateName;

  @override
  State<ScaleManagementScreen> createState() => _ScaleManagementScreenState();
}

class _ScaleManagementScreenState extends State<ScaleManagementScreen> {
  late final Stream<List<MtgScaleDefinition>> _definitions;

  @override
  void initState() {
    super.initState();
    _definitions = widget.database.watchScaleDefinitions(
      templateId: widget.templateId,
    );
  }

  Future<void> _edit(MtgScaleDefinition definition) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => ScaleCreationScreen(
          database: widget.database,
          definition: definition,
          templateName: definition.templateId == null
              ? null
              : widget.templateName,
        ),
      ),
    );
  }

  Future<void> _delete(MtgScaleDefinition definition) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l’échelle ?'),
        content: Text(
          'L’échelle « ${definition.name} » sera supprimée définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final id = definition.id;
      if (id == null) {
        throw StateError('Cannot delete a scale definition without an id.');
      }
      final deleted = await widget.database.deleteScaleDefinition(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deleted == 0
                ? 'Cette échelle n’existe plus.'
                : 'Échelle supprimée.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de supprimer l’échelle : $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gérer les échelles')),
      body: StreamBuilder<List<MtgScaleDefinition>>(
        stream: _definitions,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Impossible de charger les échelles : ${snapshot.error}',
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final definitions = snapshot.data!;
          if (definitions.isEmpty) {
            return const Center(child: Text('Aucune échelle à gérer.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: definitions.length,
            itemBuilder: (context, index) {
              final definition = definitions[index];
              final scope = definition.templateId == null
                  ? 'Globale'
                  : 'Template : ${widget.templateName ?? 'sélectionné'}';
              return Card(
                child: ListTile(
                  title: Text(definition.name),
                  subtitle: Text(scope),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Modifier ${definition.name}',
                        onPressed: () => _edit(definition),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Supprimer ${definition.name}',
                        onPressed: () => _delete(definition),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
