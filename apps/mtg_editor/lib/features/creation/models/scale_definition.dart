import 'dart:convert';

import 'package:backend_mtg/backend_mtg.dart';

class ScalePropertyDefinition {
  const ScalePropertyDefinition({required this.name, required this.type});

  final String name;
  final MTGAttributeType type;

  Map<String, Object?> toJson() => {'name': name, 'type': type.name};

  factory ScalePropertyDefinition.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final type = json['type'];
    if (name is! String || type is! String) {
      throw const FormatException('Propriété d’échelle invalide.');
    }
    return ScalePropertyDefinition(
      name: name,
      type: MTGAttributeType.values.byName(type),
    );
  }
}

class ScaleNodeTypeDefinition {
  const ScaleNodeTypeDefinition({
    required this.name,
    required this.requiredProperties,
  });

  final String name;
  final List<ScalePropertyDefinition> requiredProperties;

  Map<String, Object?> toJson() => {
    'name': name,
    'requiredProperties': requiredProperties
        .map((property) => property.toJson())
        .toList(),
  };

  factory ScaleNodeTypeDefinition.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final properties = json['requiredProperties'];
    if (name is! String || properties is! List) {
      throw const FormatException('Type de nœud invalide.');
    }
    return ScaleNodeTypeDefinition(
      name: name,
      requiredProperties: properties
          .map(
            (property) => ScalePropertyDefinition.fromJson(
              Map<String, dynamic>.from(property as Map),
            ),
          )
          .toList(),
    );
  }
}

class MtgScaleDefinition {
  const MtgScaleDefinition({
    this.id,
    this.templateId,
    required this.name,
    required this.requiredProperties,
    required this.nodeTypes,
  });

  final int? id;
  final int? templateId;
  final String name;
  final List<ScalePropertyDefinition> requiredProperties;
  final List<ScaleNodeTypeDefinition> nodeTypes;

  MtgScaleDefinition withId(int value) => MtgScaleDefinition(
    id: value,
    templateId: templateId,
    name: name,
    requiredProperties: requiredProperties,
    nodeTypes: nodeTypes,
  );

  String encode() => jsonEncode({
    'name': name,
    'requiredProperties': requiredProperties
        .map((property) => property.toJson())
        .toList(),
    'nodeTypes': nodeTypes.map((type) => type.toJson()).toList(),
  });

  factory MtgScaleDefinition.decode({
    required String encoded,
    required int id,
    required int? templateId,
  }) {
    final json = jsonDecode(encoded);
    if (json is! Map<String, dynamic> ||
        json['name'] is! String ||
        json['requiredProperties'] is! List ||
        json['nodeTypes'] is! List) {
      throw const FormatException('Définition d’échelle invalide.');
    }
    return MtgScaleDefinition(
      id: id,
      templateId: templateId,
      name: json['name'] as String,
      requiredProperties: (json['requiredProperties'] as List)
          .map(
            (property) => ScalePropertyDefinition.fromJson(
              Map<String, dynamic>.from(property as Map),
            ),
          )
          .toList(),
      nodeTypes: (json['nodeTypes'] as List)
          .map(
            (type) => ScaleNodeTypeDefinition.fromJson(
              Map<String, dynamic>.from(type as Map),
            ),
          )
          .toList(),
    );
  }
}
