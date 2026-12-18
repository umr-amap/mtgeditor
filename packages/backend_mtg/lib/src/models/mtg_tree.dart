import './mtg_node.dart';
import './mtg_scale.dart';
import './mtg_description.dart';

/// Regroupe les échelles, descriptions et nœuds d'un modèle MTG.
class MTGTree {
  String? _id;
  List<MTGScale>? _scales;
  MTGNode? _root;
  Map<String, MTGNode>? _nodes;
  List<MTGDescription>? _descriptions;
  DateTime? _dateModification;
  DateTime? _dateCreation;

  /// Crée un arbre avec ses collections et sa racine éventuelles.
  MTGTree(
      {List<MTGScale>? scales,
      MTGNode? root,
      Map<String, MTGNode>? nodes,
      List<MTGDescription>? description,
      DateTime? dateModification,
      DateTime? dateCreation}) {
    this._scales = scales;
    this._root = root;
    this._nodes = _indexByInternalId(nodes);
    this._descriptions = description;
    this._dateModification = dateModification;
    this._dateCreation = dateCreation;
  }
  String? getId() => this._id;
  setId(String? value) => this._id = value;

  /// Renvoie les échelles de l'arbre.
  List<MTGScale>? getScales() => this._scales;

  /// Remplace la liste des échelles.
  setScale(List<MTGScale>? value) => this._scales = value;

  /// Renvoie le nœud racine de l'arbre.
  MTGNode? getRoot() => this._root;

  /// Définit le nœud racine de l'arbre.
  setRoot(MTGNode? value) => this._root = value;

  /// Renvoie l'index des nœuds, associant chaque identifiant interne à son nœud.
  Map<String, MTGNode>? getNodes() => this._nodes;

  /// Remplace l'index des nœuds en utilisant leurs identifiants internes.
  setNodes(Map<String, MTGNode>? value) =>
      this._nodes = _indexByInternalId(value);

  static Map<String, MTGNode>? _indexByInternalId(
    Map<String, MTGNode>? nodes,
  ) {
    if (nodes == null) return null;
    final indexedNodes = <String, MTGNode>{};
    for (final node in nodes.values) {
      final internalId = node.getInternalId();
      final previous = indexedNodes[internalId];
      if (previous != null && !identical(previous, node)) {
        throw StateError('MTG node internal ids must be unique.');
      }
      indexedNodes[internalId] = node;
    }
    return indexedNodes;
  }

  /// Renvoie les descriptions des relations entre échelles.
  List<MTGDescription>? getDescriptions() => this._descriptions;

  /// Remplace la liste des descriptions.
  setDescriptions(List<MTGDescription>? value) => this._descriptions = value;

  /// Renvoie la date de modification de l'arbre.
  DateTime? getDateModification() => this._dateModification;

  /// Définit la date de modification de l'arbre.
  setDateModification(DateTime? value) => this._dateModification = value;

  /// Renvoie la date de création de l'arbre.
  DateTime? getDateCreation() => this._dateCreation;

  /// Définit la date de création de l'arbre.
  setDateCreation(DateTime? value) => this._dateCreation = value;

  /// Ajoute une échelle à la liste, en créant celle-ci si besoin.
  addScale(MTGScale scale) {
    this._scales ??= [];
    this._scales!.add(scale);
  }

  /// Supprime les échelles ayant le même symbole que [scale].
  void supScale(MTGScale scale) {
    this._scales?.removeWhere((s) => s.getSymbol() == scale.getSymbol());
  }

  /// Ajoute une description à la liste, en créant celle-ci si besoin.
  void addDescription(MTGDescription description) {
    this._descriptions ??= [];
    this._descriptions!.add(description);
  }

  /// Supprime les descriptions ayant la même opération et les mêmes ensembles
  /// d'échelles parentes et enfants que [description].
  void supDescription(MTGDescription description) {
    _descriptions?.removeWhere((d) {
      if (d.getOperation() != description.getOperation()) return false;

      final parentsD = d.getParents()?.map((p) => p.getSymbol()).toSet() ?? {};
      final parentsCible =
          description.getParents()?.map((p) => p.getSymbol()).toSet() ?? {};
      if (!parentsD.containsAll(parentsCible) ||
          parentsD.length != parentsCible.length) return false;

      final enfantsD = d.getEnfants()?.map((e) => e.getSymbol()).toSet() ?? {};
      final enfantsCible =
          description.getEnfants()?.map((e) => e.getSymbol()).toSet() ?? {};
      return enfantsD.containsAll(enfantsCible) &&
          enfantsD.length == enfantsCible.length;
    });
  }

  /// Ajoute [node] à l'index global sous son identifiant interne.
  void addNode(MTGNode node) {
    this._nodes ??= {};
    final internalId = node.getInternalId();
    final previous = _nodes![internalId];
    if (previous != null && !identical(previous, node)) {
      throw StateError('MTG node internal ids must be unique.');
    }
    _nodes![internalId] = node;
  }

  /// Rattache [node] à [parent], ou en fait la racine si aucune racine n'existe,
  /// puis l'ajoute à l'index global.
  void attachNode({
    required MTGNode node,
    MTGNode? parent,
    String? connexion,
  }) {
    if (parent != null) {
      parent.addDescendant(node, connexion: connexion);
    } else if (_root == null) {
      _root = node;
    }

    addNode(node);
  }

  /// Supprime récursivement [node] et ses descendants de l'arbre et de l'index.
  void supNode(MTGNode node) {
    final descendants = List<MTGNode>.from(node.getDescendants() ?? []);
    for (final enfant in descendants) {
      supNode(enfant);
    }

    node.getParent()?.supDescendant(node);

    if (identical(_root, node)) {
      _root = null;
    }

    _nodes?.remove(node.getInternalId());
  }

  /// Recherche puis supprime le nœud d'identifiant [id], s'il existe.
  void supNodeById(String id) {
    final node = getNodeById(id);
    if (node != null) {
      supNode(node);
    }
  }

  /// Supprime le nœud d'identifiant interne [internalId], s'il existe.
  void supNodeByInternalId(String internalId) {
    final node = getNodeByInternalId(internalId);
    if (node != null) supNode(node);
  }

  /// Renvoie le dernier indexé parmi les nœuds portant l'identifiant MTG [id].
  MTGNode? getNodeById(String id) {
    final indexedNodes = _nodes?.values;
    if (indexedNodes == null) return null;
    for (final node in indexedNodes.toList().reversed) {
      if (node.getId() == id) return node;
    }
    return null;
  }

  /// Renvoie tous les nœuds portant l'identifiant MTG [id].
  List<MTGNode> getNodesById(String id) {
    return (_nodes?.values ?? const <MTGNode>[])
        .where((node) => node.getId() == id)
        .toList();
  }

  /// Renvoie le nœud associé à [internalId], ou `null` s'il est absent.
  MTGNode? getNodeByInternalId(String internalId) {
    return _nodes?[internalId];
  }

  /// Recherche dans l'index le nœud ayant le même identifiant interne.
  MTGNode? getNode(MTGNode node) {
    return _nodes?[node.getInternalId()];
  }

  /// Insère [newNode] entre [nodeParent] et son enfant direct [nodeEnfant].
  /// La connexion existante de [nodeEnfant] est conservée sur le lien entre
  /// [nodeParent] et [newNode]. Lève une [ArgumentError] si [nodeEnfant] n'est
  /// pas un descendant direct de [nodeParent].
  void addMiddleNode(
    MTGNode nodeParent,
    MTGNode nodeEnfant,
    MTGNode newNode,
  ) {
    final descendants = nodeParent.getDescendants();
    final childIndex = descendants?.indexOf(nodeEnfant) ?? -1;
    if (childIndex == -1 || !identical(nodeEnfant.getParent(), nodeParent)) {
      throw ArgumentError.value(
        nodeEnfant,
        'nodeEnfant',
        'doit être un descendant direct de nodeParent',
      );
    }

    descendants![childIndex] = newNode;
    newNode.setParent(nodeParent);
    newNode.setConnexion(nodeEnfant.getConnexion());
    newNode.addDescendant(nodeEnfant);
    addNode(newNode);
  }

  /// Retire [delNode] et insère ses enfants directs à sa place chez son parent.
  ///
  /// L'ordre des enfants et leurs symboles de connexion sont conservés.
  /// Le nœud retiré est détaché et supprimé de l'index. Lève une
  /// [ArgumentError] si [delNode] n'est pas un enfant direct de son parent.
  void delMiddleNode(MTGNode delNode) {
    final parent = delNode.getParent();
    final siblings = parent?.getDescendants();
    final nodeIndex = siblings?.indexOf(delNode) ?? -1;
    if (parent == null || nodeIndex == -1) {
      throw ArgumentError.value(
        delNode,
        'delNode',
        'doit être un descendant direct de son parent',
      );
    }

    final children = List<MTGNode>.from(delNode.getDescendants() ?? []);
    siblings!
      ..removeAt(nodeIndex)
      ..insertAll(nodeIndex, children);

    for (final child in children) {
      child.setParent(parent);
    }

    delNode
      ..setParent(null)
      ..setDescendants(null);

    _nodes?.remove(delNode.getInternalId());
  }
}
