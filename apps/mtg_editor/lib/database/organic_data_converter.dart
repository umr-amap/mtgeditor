import 'dart:convert';

import 'package:backend_mtg/backend_mtg.dart';
import 'package:drift/drift.dart';

import 'mtg_tree_converter.dart';

class OrganicDataConverter extends TypeConverter<Organic, String> {
  const OrganicDataConverter();

  @override
  Organic fromSql(String fromDb) {
    final decoded = jsonDecode(fromDb);
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException('Unsupported organic data format.');
    }

    final rawTag = decoded['tag'];
    if (rawTag != null && rawTag is! String) {
      throw const FormatException('Invalid organic tag.');
    }
    final rawLongitude = decoded['longitude'];
    final rawLatitude = decoded['latitude'];
    if ((rawLongitude != null && rawLongitude is! num) ||
        (rawLatitude != null && rawLatitude is! num)) {
      throw const FormatException('Invalid organic coordinates.');
    }

    final imageUrls = decoded['imagesUrls'] == null
        ? null
        : _asList(decoded['imagesUrls'], 'image URLs').map((value) {
            if (value is! String) {
              throw const FormatException('Invalid organic image URL.');
            }
            return value;
          }).toList();
    final imageData = decoded['imagesData'] == null
        ? null
        : _asList(decoded['imagesData'], 'image data').map((value) {
            if (value is! String) {
              throw const FormatException('Invalid organic image data.');
            }
            try {
              return Uint8List.fromList(base64Decode(value));
            } on FormatException {
              throw const FormatException(
                'Invalid encoded organic image data.',
              );
            }
          }).toList();
    final mtgTrees = decoded['mtgTrees'] == null
        ? null
        : _asList(decoded['mtgTrees'], 'MTG trees').map((value) {
            if (value is! String) {
              throw const FormatException('Invalid organic MTG tree.');
            }
            return MtgTreeCodec.decode(value);
          }).toList();

    Map<String, AttributesOrganic>? attributes;
    if (decoded['attributes'] != null) {
      final rawAttributes = _asMap(decoded['attributes'], 'attributes');
      attributes = {
        for (final entry in rawAttributes.entries)
          entry.key: _decodeAttribute(entry.value),
      };
    }

    return Organic(
      rawTag ?? '',
      (rawLongitude as num?)?.toDouble(),
      (rawLatitude as num?)?.toDouble(),
      imageUrls,
      mtgTrees,
      attributes,
      imagesData: imageData,
    )..setTag(rawTag);
  }

  @override
  String toSql(Organic value) {
    return jsonEncode({
      'version': 1,
      'tag': value.getTag(),
      'longitude': value.getLongitude(),
      'latitude': value.getLatitude(),
      'imagesUrls': value.getImagesUrls(),
      'imagesData': value.getImagesData()?.map(base64Encode).toList(),
      'mtgTrees': value.getMtgTrees()?.map(MtgTreeCodec.encode).toList(),
      'attributes': value.getAttributes()?.map(
        (key, attribute) => MapEntry(key, {
          'id': attribute.getId(),
          'name': attribute.getName(),
          'description': attribute.getDescription(),
          'type': attribute.getType()?.name,
          'value': _encodeValue(attribute.getValue()),
        }),
      ),
    });
  }

  static AttributesOrganic _decodeAttribute(Object? value) {
    final data = _asMap(value, 'attribute');
    final id = data['id'];
    final name = data['name'];
    final description = data['description'];
    final type = data['type'];
    if ((id != null && id is! String) ||
        (name != null && name is! String) ||
        (description != null && description is! String) ||
        (type != null && type is! String)) {
      throw const FormatException('Invalid organic attribute metadata.');
    }
    return AttributesOrganic(
      id as String?,
      name as String?,
      description as String?,
      type: type == null
          ? null
          : MTGAttributeType.values.byName(type as String),
      value: _decodeValue(data['value']),
    );
  }

  static Object? _encodeValue(Object? value) {
    if (value is DateTime) {
      return {'kind': 'dateTime', 'value': value.toIso8601String()};
    }
    if (value is Uint8List) {
      return {'kind': 'bytes', 'value': base64Encode(value)};
    }
    if (value == null || value is String || value is num || value is bool) {
      return {'kind': 'json', 'value': value};
    }
    if (value is List<Object?>) {
      return {'kind': 'json', 'value': value.map(_encodeNestedValue).toList()};
    }
    if (value is Map<String, Object?>) {
      return {
        'kind': 'json',
        'value': value.map(
          (key, item) => MapEntry(key, _encodeNestedValue(item)),
        ),
      };
    }
    throw FormatException(
      'Unsupported organic attribute value: ${value.runtimeType}.',
    );
  }

  static Object? _encodeNestedValue(Object? value) {
    if (value is DateTime) {
      return {'__mtgeditor_kind': 'dateTime', 'value': value.toIso8601String()};
    }
    if (value is Uint8List) {
      return {'__mtgeditor_kind': 'bytes', 'value': base64Encode(value)};
    }
    if (value is List<Object?>) return value.map(_encodeNestedValue).toList();
    if (value is Map<String, Object?>) {
      return value.map((key, item) => MapEntry(key, _encodeNestedValue(item)));
    }
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    throw FormatException(
      'Unsupported organic attribute value: ${value.runtimeType}.',
    );
  }

  static Object? _decodeValue(Object? value) {
    final data = _asMap(value, 'attribute value');
    switch (data['kind']) {
      case 'dateTime':
        final date = data['value'];
        if (date is! String) {
          throw const FormatException('Invalid organic date attribute value.');
        }
        return DateTime.parse(date);
      case 'bytes':
        final bytes = data['value'];
        if (bytes is! String) {
          throw const FormatException('Invalid organic byte attribute value.');
        }
        return Uint8List.fromList(base64Decode(bytes));
      case 'json':
        return _decodeNestedValue(data['value']);
      default:
        throw const FormatException(
          'Unsupported organic attribute value format.',
        );
    }
  }

  static Object? _decodeNestedValue(Object? value) {
    if (value is List<Object?>) return value.map(_decodeNestedValue).toList();
    if (value is Map<String, dynamic>) {
      switch (value['__mtgeditor_kind']) {
        case 'dateTime':
          final date = value['value'];
          if (date is! String) {
            throw const FormatException(
              'Invalid organic date attribute value.',
            );
          }
          return DateTime.parse(date);
        case 'bytes':
          final bytes = value['value'];
          if (bytes is! String) {
            throw const FormatException(
              'Invalid organic byte attribute value.',
            );
          }
          return Uint8List.fromList(base64Decode(bytes));
        default:
          return value.map(
            (key, item) => MapEntry(key, _decodeNestedValue(item)),
          );
      }
    }
    return value;
  }

  static List<Object?> _asList(Object? value, String field) {
    if (value is List<Object?>) return value;
    throw FormatException(
      'Invalid organic data: expected a list for "$field".',
    );
  }

  static Map<String, dynamic> _asMap(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;
    throw FormatException(
      'Invalid organic data: expected an object for "$field".',
    );
  }
}
