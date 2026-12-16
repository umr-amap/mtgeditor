import 'package:backend_mtg/backend_mtg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:mtg_editor/features/parametres/screens/archive.dart';
import 'package:mtg_editor/database/app_database.dart';
import 'package:mtg_editor/features/liste_plantes/widgets/organic_card.dart';
import 'package:mtg_editor/features/liste_plantes/widgets/plant_search_bar.dart';
import 'package:mtg_editor/features/creation/screens/create_plant.dart';
import 'package:mtg_editor/features/parametres/screens/parametre.dart';

class ListPlantesScreen extends StatefulWidget {
  /// Créer un [StatefulWidget] pour instancier des
  ///
  /// [State]
  /// Page Principale: Liste des Plantes
  const ListPlantesScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<ListPlantesScreen> createState() => _ListPlantesScreenState();
}

class _ListPlantesScreenState extends State<ListPlantesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedIndex = 0;
  int _creationVersion = 0;
  int _creationInitialTab = 0;
  OrganicEntry? _editingOrganic;
  Future<Organic?>? _editingOrganicFuture;

  @override
  void initState() {
    super.initState();
  }

  void _showPlantList() {
    setState(() {
      _selectedIndex = 0;
      _editingOrganic = null;
      _editingOrganicFuture = null;
    });
  }

  void _startPlantCreation({int initialTab = 0}) {
    setState(() {
      _creationVersion++;
      _creationInitialTab = initialTab;
      _editingOrganic = null;
      _editingOrganicFuture = null;
      _selectedIndex = 1;
    });
  }

  void _startPlantModification(OrganicEntry organic) {
    setState(() {
      _creationVersion++;
      _creationInitialTab = 1;
      _editingOrganic = organic;
      _editingOrganicFuture = widget.database.loadOrganicData(organic.id);
      _selectedIndex = 1;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterPlants(String query) {
    setState(() {
      _searchQuery = query.trim().toLowerCase();
    });
  }

  Widget _buildPlantList() {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: PlantSearchBar(
              controller: _searchController,
              onChanged: _filterPlants,
            ),
          ),
          Expanded(
            /// Écoute les flux de la base de données
            child: StreamBuilder<List<OrganicEntry>>(
              stream: widget.database.watchOrganics(searchQuery: _searchQuery),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Impossible de charger les plantes : ${snapshot.error}',
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final plants = snapshot.data!;
                if (plants.isEmpty) {
                  return const Center(child: Text('Aucune plante trouvée'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: plants.length,
                  itemBuilder: (context, index) {
                    return Dismissible(
                      key: UniqueKey(),
                      background: Container(
                        color: Colors.redAccent,
                        child: const Icon(Icons.delete),
                      ),
                      child: plants[index].toWidget(
                        context,
                        onTap: () => _startPlantModification(plants[index]),
                      ),
                      onDismissed: (DismissDirection direction) {
                        widget.database.deleteOrganic(plants[index].id);
                        ArchiveApp.add(plants[index]);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlantEditor() {
    final organic = _editingOrganic;
    if (organic == null) {
      return TabBarScreen(
        database: widget.database,
        initialTab: _creationInitialTab,
        onBackToPlants: _showPlantList,
      );
    }

    return FutureBuilder<Organic?>(
      future: _editingOrganicFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Impossible de charger la plante : ${snapshot.error}'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _showPlantList,
                    child: const Text('Retour aux plantes'),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        final organicData = snapshot.data;
        if (organicData == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Aucun arbre MTG enregistré pour ${organic.name}.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _showPlantList,
                    child: const Text('Retour aux plantes'),
                  ),
                ],
              ),
            ),
          );
        }

        return TabBarScreen(
          key: ValueKey('edit-${organic.id}'),
          database: widget.database,
          organic: organic,
          initialTree: organicData.getMtgTree(0) ?? MTGTree(),
          initialOrganicData: organicData,
          initialTab: 1,
          onBackToPlants: _showPlantList,
        );
      },
    );
  }

  /// Page BottomNavigation pour naviger à travers les trois grandes pages de l'application
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          if (index == 1) {
            _startPlantCreation();
            return;
          }
          setState(() => _selectedIndex = index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Symbols.psychiatry, size: 24),
            label: 'Plantes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline, size: 24),
            label: 'Création',
          ),
          BottomNavigationBarItem(
            icon: Icon(Symbols.settings, size: 24),
            label: 'Paramètres',
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildPlantList(),
          KeyedSubtree(
            key: ValueKey(_creationVersion),
            child: _buildPlantEditor(),
          ),
          EcranSettings(database: widget.database),
        ],
      ),
    );
  }
}
