import 'mtg_attribute.dart';

/// Regroupe les attributs associés à un matériau organique.
class AttributesOrganic {
  String? id;
  String? name;
  String? description;
  Object? value;
  MTGAttributeType? type;

  /// Crée un attribut organique avec ses métadonnées et sa valeur typée.
  AttributesOrganic(
    String? id,
    String? name,
    String? description, {
    Object? value,
    MTGAttributeType? type,
  }) {
    this.id = id;
    this.name = name;
    this.description = description;
    this.value = value;
    this.type = type;
  }

  /// Renvoie l'identifiant de ce matériau organique.
  String? getId() => id;

  /// Définit l'identifiant de ce matériau organique à [id].
  void setId(String? id) => this.id = id;

  /// Renvoie le nom de ce matériau organique.
  String? getName() => name;

  /// Définit le nom de ce matériau organique à [name].
  void setName(String? name) => this.name = name;

  /// Renvoie la description de ce matériau organique.
  String? getDescription() => description;

  /// Définit la description de ce matériau organique à [description].
  void setDescription(String? description) => this.description = description;

  /// Renvoie la valeur de cet attribut.
  Object? getValue() => value;

  /// Définit la valeur de cet attribut.
  void setValue(Object? value) => this.value = value;

  /// Renvoie le type de la valeur.
  MTGAttributeType? getType() => type;

  /// Définit le type de la valeur.
  void setType(MTGAttributeType? type) => this.type = type;
}