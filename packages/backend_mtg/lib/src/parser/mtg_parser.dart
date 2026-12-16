/// Analyse les lignes d'un fichier MTG et extrait ses différentes sections.
class MTGParser {
  List<String> lines;
  int index = 0;
  MTGParser({
    required this.lines,
  });

  Map<int, dynamic> classes = {};
  Map<int, dynamic> descriptions = {};
  Map<int, dynamic> features = {};
  Map<int, dynamic> mtg = {};
  String code = "";

  /// Parcourt les lignes et renvoie les données analysées dans une map
  /// contenant les sections MTG, CLASSES, DESCRIPTION, FEATURES et CODE.
  Map<String, dynamic> parseMtgFile() {
    while (index < lines.length) {
      String currentLine = lines[index].trim();

      if (!isAnySection(currentLine)) {
        index++;
        continue;
      }
      if (isSection(currentLine, 'CODE')) {
        code = currentLine
            .replaceFirst(
              RegExp(r'^CODE[ \t]*:[ \t]*'),
              '',
            )
            .trim();

        index++;
        continue;
      }
      if (isSection(currentLine, "CLASSES")) {
        final (parsedClasses, nextIndex) = parseSection(
          ["SYMBOL", "SCALE", "DECOMPOSITION", "INDEXATION", "DEFINITION"],
          index,
          "CLASSES",
        );

        classes = parsedClasses;
        index = nextIndex;
        continue;
      }

      if (isSection(currentLine, 'FEATURES')) {
        final (parsedFeatures, nextIndex) = parseSection(
          ["NAME", "TYPE"],
          index,
          "FEATURES",
        );

        features = parsedFeatures;
        index = nextIndex;
        continue;
      }

      if (isSection(currentLine, 'DESCRIPTION')) {
        final (parsedDescription, nextIndex) = parseSection(
            ["LEFT", "RIGHT", "RELTYPE", "MAX"], index, 'DESCRIPTION');
        descriptions = parsedDescription;
        index = nextIndex;
        continue;
      }

      if (isSection(currentLine, 'MTG')) {
        final (mtgParsed, nextIndex) = parseMtg(
          index,
          scaleClasses: _parsedScaleClasses(),
        );
        mtg = mtgParsed;
        index = nextIndex;
        continue;
      }

      // Sécurité supplémentaire si une section reconnue par isAnySection n'est pas gérée explicitement
      index++;
    }

    return {
      'mtg': mtg,
      'classes': classes,
      'description': descriptions,
      'features': features,
      'code': code,
    };
  }

  /// Indique si [line] est l'en-tête de la section [section].
  /// Renvoie `false` si aucun nom de section n'est fourni.
  bool isSection(String line, [String? section]) {
    if (section != null) {
      switch (section) {
        case 'CODE':
          return RegExp(r'^CODE[ \t]*:').hasMatch(line);

        case 'CLASSES':
          return RegExp(r'^CLASSES[ \t]*:').hasMatch(line);

        case 'DESCRIPTION':
          return RegExp(r'^DESCRIPTION[ \t]*:').hasMatch(line);

        case 'FEATURES':
          return RegExp(r'^FEATURES[ \t]*:').hasMatch(line);

        case 'MTG':
          return RegExp(r'^MTG[ \t]*:').hasMatch(line);

        default:
          return RegExp(
            '${RegExp.escape(section)}[ \t]*:',
          ).hasMatch(line);
      }
    }
    return false;
  }

  /// Analyse une section tabulaire à partir de [index], en associant chaque
  /// valeur à son en-tête, puis renvoie les lignes analysées et l'index suivant.
  /// [line] lit la ligne pour pour savoir si c'est un section n'importe
  bool isAnySection(String line) {
    const sections = ['CODE', 'CLASSES', 'DESCRIPTION', 'FEATURES', 'MTG'];
    return sections.any((section) => isSection(line.trim(), section));
  }

  ///permet de lire un section d'un fichier mtg autre que la section "MTG"
  ///[index]la ligne
  ///
  (Map<int, Map<String, String>>, int) parseSection(
      List<String> header, int index,
      [String? section]) {
    if (index >= lines.length) {
      throw FormatException('Section introuvable ou fichier incomplet');
    }

    if (!isAnySection(lines[index])) {
      throw FormatException('Section incorrecte');
    }

    final lignes = <int, Map<String, String>>{};

    // Passer à la ligne du header
    final actualHeader = _trimTrailingEmptyFields(
      lines[index + 1].split('\t').map((e) => e.trim()).toList(),
    );

    if (actualHeader.length != header.length) {
      throw FormatException('Header incorrect dans la section $section');
    }

    // Passer à la première ligne de données
    index++;

    int i = 1;

    while (index < lines.length && !isAnySection(lines[index])) {
      if (lines[index].trim().isEmpty) {
        index++;
        continue;
      }

      final values = _trimTrailingEmptyFields(
        lines[index].split('\t').map((value) => value.trim()).toList(),
      );

      if (values.length > header.length) {
        throw FormatException('The number of values does not match the header');
      }

      final row = <String, String>{};

      for (var j = 0; j < header.length; j++) {
        row[header[j]] = j < values.length ? values[j] : '';
      }

      lignes[i] = row;

      i++;
      index++;
    }

    return (lignes, index);
  }

  /// Analyse les lignes de la section MTG et renvoie les entités avec leurs
  /// attributs ; les valeurs d'attribut vides sont représentées par `null`.
  /// [index] la ligne du fichier
  (Map<int, Map<String, String?>>, int) parseMtg(
    int index, {
    List<Map<String, String>> scaleClasses = const [],
  }) {
    final result = <int, Map<String, String?>>{};
    final sortedScaleClasses = [...scaleClasses]..sort(
        (left, right) => (right['SYMBOL']?.length ?? 0).compareTo(
          left['SYMBOL']?.length ?? 0,
        ),
      );
    Map<String, String>? defaultScaleClass;
    for (final scaleClass in scaleClasses) {
      if (scaleClass['SCALE'] == '0') {
        defaultScaleClass = scaleClass;
        break;
      }
    }
    var previousScaleClass = defaultScaleClass;

    final featureTypes = <String, String>{};
    for (final entry in features.entries.skip(1)) {
      final feature = entry.value as Map<String, String>;
      final name = feature['NAME'];
      final type = feature['TYPE'];
      if (name != null && name.isNotEmpty && type != null && type.isNotEmpty) {
        featureTypes[name] = type;
      }
    }
    var headerIndex = index + 1;
    while (headerIndex < lines.length && lines[headerIndex].trim().isEmpty) {
      headerIndex++;
    }
    if (headerIndex >= lines.length) {
      throw const FormatException('Header MTG manquant');
    }
    final headers = _trimTrailingEmptyFields(
      lines[headerIndex].split('\t').map((header) => header.trim()).toList(),
    );
    index = headerIndex + 1;
    while (index < lines.length && lines[index].trim().isEmpty) {
      index++;
    }

    var rowNumber = 1;

    while (index < lines.length && !isAnySection(lines[index].trim())) {
      if (lines[index].trim().isEmpty) {
        index++;
        continue;
      }

      final values = _trimTrailingEmptyFields(
        lines[index].split('\t').map((value) => value.trim()).toList(),
      );
      final entityColumn =
          values.indexWhere((value) => value.trim().isNotEmpty);
      if (entityColumn == -1) {
        throw const FormatException('Code d’entité MTG manquant');
      }

      final firstFeatureColumn = headers.indexWhere(
        (header) => header.isNotEmpty,
        1,
      );
      final blankHeaderColumns =
          firstFeatureColumn == -1 ? 0 : firstFeatureColumn - 1;
      final valueShift = entityColumn > blankHeaderColumns
          ? entityColumn - blankHeaderColumns
          : 0;

      if (values.length > headers.length + valueShift) {
        throw const FormatException(
          'Une ligne MTG contient plus de colonnes que son en-tête',
        );
      }

      final row = <String, String?>{};

      row['ENTITY-CODE'] = values[entityColumn];
      final scaleClass = _scaleClassForEntityCode(
            row['ENTITY-CODE']!,
            sortedScaleClasses,
          ) ??
          previousScaleClass ??
          defaultScaleClass;
      if (scaleClass != null) {
        previousScaleClass = scaleClass;
      }

      for (var column = 1; column < headers.length; column++) {
        final name = headers[column];
        if (name.isEmpty) continue;

        final valueColumn = column + valueShift;
        final value = valueColumn < values.length ? values[valueColumn] : '';

        final featureType = featureTypes[name];
        if (value.isNotEmpty &&
            featureType != null &&
            !_isValidFeatureValue(value, featureType)) {
          throw FormatException(
            'Valeur "$value" invalide pour l’attribut "$name" '
            'de type $featureType à la ligne MTG $rowNumber',
          );
        }

        row[name] = value.isEmpty ? null : value;
      }

      if (scaleClass != null) {
        row['SCALE'] = scaleClass['SCALE'];
        row['SCALE-SYMBOL'] = scaleClass['SYMBOL'];
      }

      result[rowNumber] = row;
      rowNumber++;
      index++;
    }

    return (result, index);
  }

  bool _isValidFeatureValue(String value, String type) {
    switch (type.trim().toUpperCase()) {
      case 'ALPHA':
      case 'STRING':
        return true;
      case 'INT':
        return int.tryParse(value) != null;
      case 'REAL':
        final number = double.tryParse(value);
        return number != null && number.isFinite;
      case 'BOOLEAN':
        return const {'0', '1', 'TRUE', 'FALSE'}.contains(value.toUpperCase());
      case 'DD/MM/YY':
        final match =
            RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{2}|\d{4})$').firstMatch(value);
        if (match == null) return false;
        final day = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final year = int.parse(match.group(3)!);
        final date = DateTime(year, month, day);
        return date.year == year && date.month == month && date.day == day;
      default:
        return false;
    }
  }

  List<Map<String, String>> _parsedScaleClasses() {
    return classes.entries
        .skip(1)
        .map((entry) => entry.value as Map<String, String>)
        .toList();
  }

  Map<String, String>? _scaleClassForEntityCode(
    String entityCode,
    List<Map<String, String>> scaleClasses,
  ) {
    var code = entityCode.trim();
    if (code.startsWith('^')) code = code.substring(1);
    if (code.startsWith('/') || code.startsWith('+') || code.startsWith('<')) {
      code = code.substring(1);
    }

    Map<String, String>? matchingClass;
    for (final part in code.split(RegExp(r'[/+<>]+'))) {
      for (final scaleClass in scaleClasses) {
        final symbol = scaleClass['SYMBOL'];
        if (symbol != null && symbol.isNotEmpty && part.startsWith(symbol)) {
          matchingClass = scaleClass;
          break;
        }
      }
    }
    return matchingClass;
  }

  List<String> _trimTrailingEmptyFields(List<String> fields) {
    while (fields.isNotEmpty && fields.last.isEmpty) {
      fields.removeLast();
    }
    return fields;
  }
}
