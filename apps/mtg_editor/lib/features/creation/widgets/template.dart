import 'package:file_picker/file_picker.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/addon/notification_toast.dart';
import 'package:mtg_editor/features/creation/models/scale_definition.dart';
import 'package:mtg_editor/features/creation/screens/scale_creation_screen.dart';
import 'package:mtg_editor/features/creation/screens/scale_management_screen.dart';
import 'package:mtg_editor/features/parametres/screens/mytheme.dart';

class TemplateView extends StatefulWidget {
  final ValueChanged<String> onContinue;
  final Future<void> Function(PlatformFile file) onImport;
  final ValueChanged<OrganicEntry?>? onTemplateChanged;
  final ValueChanged<MtgScaleDefinition?>? onScaleDefinitionChanged;
  final AppDatabase database;

  const TemplateView({
    super.key,
    required this.onContinue,
    required this.onImport,
    required this.database,
    this.onTemplateChanged,
    this.onScaleDefinitionChanged,
  });

  @override
  State<TemplateView> createState() => _TemplateViewState();
}

class _TemplateViewState extends State<TemplateView> {
  final _formKey = GlobalKey<FormBuilderState>();
  late Stream<List<OrganicEntry>> _templatesStream;
  late Stream<List<MtgScaleDefinition>> _scaleDefinitionsStream;
  OrganicEntry? _selectedTemplate;
  MtgScaleDefinition? _selectedDefinition;

  @override
  void initState() {
    super.initState();
    _templatesStream = widget.database.watchOrganics();
    _scaleDefinitionsStream = widget.database.watchScaleDefinitions();
  }

  @override
  void didUpdateWidget(covariant TemplateView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.database != widget.database) {
      _templatesStream = widget.database.watchOrganics();
      _scaleDefinitionsStream = widget.database.watchScaleDefinitions(
        templateId: _selectedTemplate?.id,
      );
    }
  }

  Future<void> _importMTG() async {
    try {
        final mtgFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['mtg'],
      );
      if (!mounted || mtgFile == null) return;
      await widget.onImport(mtgFile);
    } catch (error) {
      if (!mounted) return;
      NotificationToast.show(
        context,
        isSuccess: false,
        message: 'Impossible de sélectionner le fichier MTG : $error',
      );
    }
  }

  Future<void> _addScale({required bool global}) async {
    final template = global ? null : _selectedTemplate;
    if (!global && template == null) return;
    await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => ScaleCreationScreen(
          database: widget.database,
          templateId: template?.id,
          templateName: template?.name,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _manageScales() async {
    setState(() => _selectedDefinition = null);
    _formKey.currentState?.reset();
    widget.onScaleDefinitionChanged?.call(null);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ScaleManagementScreen(
          database: widget.database,
          templateId: _selectedTemplate?.id,
          templateName: _selectedTemplate?.name,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _selectedDefinition = null);
    _formKey.currentState?.reset();
    widget.onScaleDefinitionChanged?.call(null);
  }

  void _selectTemplate(OrganicEntry? template) {
    setState(() {
      _selectedTemplate = template;
      _selectedDefinition = null;
      _scaleDefinitionsStream = widget.database.watchScaleDefinitions(
        templateId: template?.id,
      );
    });
    _formKey.currentState?.reset();
    widget.onTemplateChanged?.call(template);
    widget.onScaleDefinitionChanged?.call(null);
  }

  void _submitForm() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.saveAndValidate()) return;
    final selectedValue = formState.value['typeEchelle'] as String;
    widget.onContinue(_selectedDefinition?.name ?? selectedValue);
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).brightness == Brightness.dark
        ? MyTheme.darkSurface
        : Colors.grey.shade200;

    return Card(
      color: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<List<OrganicEntry>>(
          stream: _templatesStream,
          builder: (context, plantsSnapshot) {
            if (plantsSnapshot.hasError) {
              return Center(
                child: Text(
                  'Impossible de charger les templates : ${plantsSnapshot.error}',
                ),
              );
            }
            if (!plantsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final templates = plantsSnapshot.data!;
            if (_selectedTemplate != null &&
                !templates.any((item) => item.id == _selectedTemplate!.id)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _selectTemplate(null);
              });
            }

            return StreamBuilder<List<MtgScaleDefinition>>(
              stream: _scaleDefinitionsStream,
              builder: (context, scalesSnapshot) {
                if (scalesSnapshot.hasError) {
                  return Center(
                    child: Text(
                      'Impossible de charger les échelles : ${scalesSnapshot.error}',
                    ),
                  );
                }
                final definitions =
                    scalesSnapshot.data ?? const <MtgScaleDefinition>[];
                return FormBuilder(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      const Text('Échelle de la plante'),
                      const SizedBox(height: 8),
                      FormBuilderDropdown<String>(
                        name: 'typeEchelle',
                        decoration: InputDecoration(
                          hintText: 'Sélectionner une échelle',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        onChanged: (value) {
                          final id = value?.startsWith('definition:') == true
                              ? int.tryParse(value!.substring(11))
                              : null;
                          _selectedDefinition = null;
                          for (final definition in definitions) {
                            if (definition.id == id) {
                              _selectedDefinition = definition;
                              break;
                            }
                          }
                          widget.onScaleDefinitionChanged?.call(
                            _selectedDefinition,
                          );
                        },
                        items: [
                          ...['Plante', 'Axe', 'Phytomère'].map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          ),
                          ...definitions.map(
                            (item) => DropdownMenuItem(
                              value: 'definition:${item.id}',
                              child: Text(item.name),
                            ),
                          ),
                        ],
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Vous devez entrer l’échelle en premier.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Templates disponibles',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: templates.isEmpty
                            ? const Center(
                                child: Text(
                                  'Aucune plante enregistrée. Les échelles globales restent disponibles.',
                                ),
                              )
                            : ListView.builder(
                                itemCount: templates.length,
                                itemBuilder: (context, index) {
                                  final template = templates[index];
                                  final selected =
                                      template.id == _selectedTemplate?.id;
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: ListTile(
                                      selected: selected,
                                      leading: Icon(
                                        selected
                                            ? Icons.check_circle
                                            : Icons.park_outlined,
                                      ),
                                      title: Text(template.name),
                                      subtitle: Text(
                                        '${template.nodeCount} nœud${template.nodeCount == 1 ? '' : 's'}'
                                        '${template.species == null ? '' : ' • ${template.species}'}',
                                      ),
                                      onTap: () => _selectTemplate(
                                        selected ? null : template,
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      if (_selectedTemplate != null)
                        OutlinedButton.icon(
                          onPressed: () => _addScale(global: false),
                          icon: const Icon(Icons.add),
                          label: Text(
                            'Ajouter une échelle à ${_selectedTemplate!.name}',
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => _addScale(global: true),
                        icon: const Icon(Icons.public),
                        label: const Text('Ajouter une échelle globale'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _manageScales,
                        icon: const Icon(Icons.settings_outlined),
                        label: const Text('Gérer les échelles'),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _importMTG,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.file_upload_outlined),
                            SizedBox(width: 8),
                            Text('Importer MTG'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _submitForm,
                        child: const Text('Continuer'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
