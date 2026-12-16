import 'dart:io';

import '../models/mtg_attribute.dart';
import '../models/mtg_description.dart';
import '../models/mtg_node.dart';
import '../models/mtg_scale.dart';
import 'mtg_parser.dart';

/// Lit un fichier MTG et construit les objets correspondant à ses données.
class Reader {
  final String path;

  const Reader({
    required this.path,
  });

/// Lit et analyse le fichier, puis renvoie les nœuds, classes,
/// descriptions et attributs sous forme de listes.
  Future<Map<String, dynamic>> read() async {
    final lines = await File(path).readAsLines();
    final parser = MTGParser(lines: lines);
    List<MTGAttribute> attributes = [];
    List<MTGDescription> descriptions = [];
    List<MTGNode> nodes = [];
    List<MTGScale> classes = [];
    final result = parser.parseMtgFile();
    final features = result['features'] as Map<int, dynamic>;
    for (final entry in features.entries.skip(1)) {
      final row = entry.value as Map<String, String>;
      attributes.add(MTGAttribute(
          name: row['NAME'], type: parseAttributeType(row['TYPE']!)));
    }
    final classe = result['classes'] as Map<int, dynamic>;
    for (final entry in classe.entries.skip(1)) {
      final row = entry.value as Map<String, String>;
      classes.add(
          MTGScale(symbol: row['SYMBOL'], echelle: int.parse(row['SCALE']!)));
    }
    final scalesBySymbol = <String, MTGScale>{
      for (final scale in classes)
        if (scale.getSymbol() case final String symbol) symbol: scale,
    };
    final description = result['description'] as Map<int, dynamic>;
    for (final entry in description.entries.skip(1)) {
      final row = entry.value as Map<String, String>;
      int? lim;
      if (row["MAX"] == "?") {
        lim = null;
      } else {
        lim = int.parse(row["MAX"]!);
      }
      descriptions.add(MTGDescription(
          parents: parseSymbols(row['LEFT']!, classes),
          enfants: parseSymbols(row['RIGHT']!, classes),
          operation: row['RELTYPE'],
          limite: lim));
    }
    final lastNodeByScale = <int, MTGNode>{};
    final lastRuleByScale = <int, MTGNode>{};
    final mtgRow = result['mtg'] as Map<int, dynamic>;
    for (final entry in mtgRow.entries) {
      final row = entry.value as Map<String, String?>;
      final entityCode = _parseEntityCode(row['ENTITY-CODE']!);
      final scale = scalesBySymbol[row['SCALE-SYMBOL']];
      final node = MTGNode(
        id: entityCode.id,
        scale: scale,
        attributes: {},
        connexion: entityCode.connexion,
      );

      final scaleLevel = scale?.getEchelle();
      MTGNode? parent;
      if (scaleLevel == null) {
        parent = nodes.isEmpty ? null : nodes.last;
      } else if (entityCode.connexion == '/') {
        parent = _previousLowerScaleNode(nodes, scaleLevel);
      } else if (entityCode.hasRule) {
        parent = lastRuleByScale[scaleLevel] ?? lastNodeByScale[scaleLevel];
      } else {
        parent = lastNodeByScale[scaleLevel];
      }
      parent?.addDescendant(node, connexion: entityCode.connexion);

      if (scaleLevel != null) {
        lastNodeByScale[scaleLevel] = node;
        if (entityCode.hasRule) {
          lastRuleByScale[scaleLevel] = node;
        }
      }

      for (final attribute in attributes) {
        final name = attribute.getName();
        if (name == null) continue;

        final rawValue = row[name];
        if (rawValue == null || rawValue.isEmpty) continue;

        // À cet endroit, convertis rawValue selon attribute.getType().
        node.getAttributes()![attribute] = rawValue;
      }
      nodes.add(node);
    }

    return {
      'nodes': nodes,
      'classes': classes,
      'description': descriptions,
      'features': attributes,
    };
  }

  MTGNode? _previousLowerScaleNode(List<MTGNode> nodes, int scaleLevel) {
    for (final candidate in nodes.reversed) {
      final candidateScale = candidate.getScale()?.getEchelle();
      if (candidateScale != null && candidateScale < scaleLevel) {
        return candidate;
      }
    }
    return null;
  }

/// Convertit un nom de type MTG en type d'attribut.
/// Lève une [FormatException] si le type n'est pas pris en charge.
  MTGAttributeType parseAttributeType(String rawType) {
    switch (rawType.trim().toUpperCase()) {
      case 'ALPHA':
        return MTGAttributeType.String;
      case 'REAL':
        return MTGAttributeType.double;
      case 'BOOLEAN':
        return MTGAttributeType.Bool;
      case 'DD/MM/YY':
        return MTGAttributeType.Date;
      default:
        throw FormatException('Type MTG non pris en charge : $rawType');
    }
  }

/// Renvoie les classes dont le symbole est présent dans [symbol].
  List<MTGScale> parseSymbols(String symbol, List<MTGScale> classes) {
    List<MTGScale> result = [];
    for (MTGScale c in classes) {
      if (symbol.contains(c.getSymbol() as Pattern)) {
        result.add(c);
      }
    }
    return result;
  }

/// Sépare le code d'entité en identifiant, connexion éventuelle
/// et indicateur de règle.
  ({String id, String? connexion, bool hasRule}) _parseEntityCode(
    String entityCode,
  ) {
    var code = entityCode;
    var hasRule = false;
    if (code.startsWith('^')) {
      hasRule = true;
      code = code.substring(1);
    }

    String? connexion;
    if (code.startsWith('+') || code.startsWith('/') || code.startsWith('<')) {
      connexion = code[0];
      code = code.substring(1);
    }

    // In the format '/' is both the connection symbol and part of the id.
    final id = code;
    return (id: id, connexion: connexion, hasRule: hasRule);
  }
}
