import 'package:file_picker/file_picker.dart';
import 'package:backend_mtg/backend_mtg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/addon/notification_toast.dart';

import '../widgets/template.dart';
import '../widgets/propriete.dart';
import '../../topologie/screens/topology_screen.dart';

void main() => runApp(const PlantCreateApp());

class PlantCreateApp extends StatelessWidget {
  const PlantCreateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return TabBarScreen(database: AppDatabase());
  }
}

class TabBarScreen extends StatefulWidget {
  const TabBarScreen({
    super.key,
    required this.database,
    this.onBackToPlants,
    this.initialTab = 0,
    this.organic,
    this.initialTree,
    this.initialOrganicData,
  }) : assert(initialTab >= 0 && initialTab < 3),
       assert(organic == null || initialTree != null);

  final AppDatabase database;
  final void Function()? onBackToPlants;
  final int initialTab;
  final OrganicEntry? organic;
  final MTGTree? initialTree;
  final Organic? initialOrganicData;

  @override
  State<TabBarScreen> createState() => _TabBarState();
}

/// [AnimationController]s can be created with `vsync: this` because of
/// [TickerProviderStateMixin].
class _TabBarState extends State<TabBarScreen> {
  int _selectedTab = 0;
  String? _scale;
  String? _plantName;
  Organic? _organicData;
  late final MTGTree _tree;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _tree = widget.initialTree ?? MTGTree();
    _plantName = widget.organic?.name;
    _organicData = widget.initialOrganicData;
    _scale = _tree.getRoot()?.getScale()?.getSymbol();
  }

  void _goToNextTab() {
    if (_selectedTab < 2) {
      setState(() {
        _selectedTab++;
      });
    }
  }

  void _goToPreviousTab() {
    if (widget.organic != null && _selectedTab == 1) {
      widget.onBackToPlants?.call();
      if (widget.onBackToPlants == null) Navigator.pop(context);
      return;
    }

    if (_selectedTab > 0) {
      setState(() {
        _selectedTab--;
      });
      return;
    } else {
      if (widget.onBackToPlants != null) {
        widget.onBackToPlants!();
      } else {
        Navigator.pop(context);
      }
    }
  }

  void _selectTab(int index) {
    if (index <= _selectedTab) {
      setState(() => _selectedTab = index);
    }
  }

  Future<void> _savePlant() async {
    final name = _plantName;
    if (name == null ||
        name.trim().isEmpty ||
        (widget.organic == null && _scale == null)) {
      return;
    }

    await widget.database.saveOrganic(
      id: widget.organic?.id,
      name: name,
      species: widget.organic?.species,
      mtgTree: _tree,
      organicData: _organicData,
    );
    if (!mounted) return;
    widget.onBackToPlants?.call();
    if (widget.onBackToPlants == null) {
      Navigator.pop(context);
    }
  }

  Future<void> _importMTG(PlatformFile file) async {
    try {
      if (!file.name.toLowerCase().endsWith('.mtg')) {
        throw const FormatException('Le fichier doit avoir l’extension .mtg.');
      }

      final path = file.path;
      if (path == null || path.isEmpty) {
        throw const FormatException(
          'Cette plateforme ne fournit pas de chemin de fichier. '
          'Le lecteur MTG actuel nécessite un chemin local.',
        );
      }

      final name = file.name
          .replaceFirst(RegExp(r'\.mtg$', caseSensitive: false), '')
          .trim();
      if (name.isEmpty) {
        throw const FormatException(
          'Le fichier ne contient pas de nom valide.',
        );
      }

      final parsedData = await Reader(path: path).read();
      final importedTree = _buildImportedTree(parsedData);
      await widget.database.saveOrganic(name: name, mtgTree: importedTree);

      if (!mounted) return;
      NotificationToast.show(
        context,
        isSuccess: true,
        message: 'Le fichier « $name » a été importé.',
      );
      if (widget.onBackToPlants != null) {
        widget.onBackToPlants!();
      } else {
        Navigator.pop(context);
      }
    } on FormatException catch (error) {
      if (!mounted) return;
      NotificationToast.show(
        context,
        isSuccess: false,
        message: 'Fichier MTG invalide : ${error.message}',
      );
    } catch (error) {
      if (!mounted) return;
      NotificationToast.show(
        context,
        isSuccess: false,
        message: 'Impossible d’importer le fichier MTG : $error',
      );
    }
  }

  MTGTree _buildImportedTree(Map<String, dynamic> parsedData) {
    final nodes = parsedData['nodes'] as List<MTGNode>;
    if (nodes.isEmpty) {
      throw const FormatException('Le fichier ne contient aucun nœud MTG.');
    }

    final root = nodes.first;
    final nodesByInternalId = <String, MTGNode>{};
    for (final node in nodes) {
      final id = node.getId();
      if (id == null || id.trim().isEmpty) {
        throw const FormatException(
          'Un nœud MTG ne possède pas d’identifiant.',
        );
      }
      nodesByInternalId[node.getInternalId()] = node;
    }

    for (final node in nodes.skip(1)) {
      final parent = node.getParent();
      if (parent == null) {
        root.addDescendant(node, connexion: node.getConnexion());
      } else if (!(parent.getDescendants()?.contains(node) ?? false)) {
        parent.addDescendant(node, connexion: node.getConnexion());
      }
    }

    return MTGTree(
      scales: parsedData['classes'] as List<MTGScale>,
      root: root,
      nodes: nodesByInternalId,
      description: parsedData['description'] as List<MTGDescription>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goToPreviousTab,
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 25.0),
            child: IconButton(
              onPressed: () {
                if (widget.onBackToPlants != null) {
                  widget.onBackToPlants!();
                } else {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Row(
                children: [
                  if (widget.organic == null)
                    _buildTab(label: 'Templates', index: 0),
                  _buildTab(label: 'Propriétés', index: 1),
                  _buildTab(label: 'Topologie', index: 2),
                ],
              ),
            ),
            const SizedBox(height: 8.0),
            Expanded(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  if (widget.organic == null)
                    TemplateView(
                      onContinue: (scale) {
                        _scale = scale;
                        _goToNextTab();
                      },
                      onImport: _importMTG,
                    )
                  else
                    const SizedBox.shrink(),
                  ProprieteView(
                    initialName: widget.organic?.name,
                    initialOrganic: widget.initialOrganicData,
                    onSubmit: (result) {
                      _organicData = result.organic;
                    },
                    onContinue: (name) {
                      if (widget.organic == null && _scale == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Choisissez une échelle dans l’onglet Templates avant de continuer.",
                            ),
                          ),
                        );
                        return;
                      }

                      _plantName = name;
                      if (widget.organic == null) {
                        final root = MTGNode(
                          id: name.trim(),
                          scale: MTGScale(symbol: _scale),
                        );
                        _tree
                          ..setRoot(root)
                          ..setNodes({root.getInternalId(): root});
                      }
                      _goToNextTab();
                    },
                  ),
                  _plantName == null
                      ? const Center(
                          child: Text(
                            'Renseignez le nom de la plante pour continuer.',
                          ),
                        )
                      : TopologyScreen(tree: _tree, onSave: _savePlant),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab({required String label, required int index}) {
    final isSelected = _selectedTab == index;
    final isActive = index <= _selectedTab;
    final color = isActive ? const Color(0xFF9B75B5) : Colors.grey.shade300;

    return Expanded(
      child: InkWell(
        onTap: isActive ? () => _selectTab(index) : null,
        borderRadius: BorderRadius.circular(8.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF8D5DAF) : Colors.grey,
                ),
              ),
              const SizedBox(height: 6.0),
              SizedBox(
                height: 8.0,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
