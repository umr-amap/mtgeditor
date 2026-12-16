import 'dart:async';
import 'dart:typed_data';

import 'package:backend_mtg/backend_mtg.dart';
import 'package:latlong2/latlong.dart';
import 'package:mtg_editor/features/creation/widgets/map.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/parametres/screens/mytheme.dart';

class ProprieteResult {
  final String name;
  final Organic organic;

  const ProprieteResult({required this.name, required this.organic});
}

class ProprieteView extends StatefulWidget {
  final ValueChanged<String> onContinue;
  final String? initialName;
  final Organic? initialOrganic;
  final ValueChanged<ProprieteResult>? onSubmit;

  const ProprieteView({
    super.key,
    required this.onContinue,
    this.initialName,
    this.initialOrganic,
    this.onSubmit,
  });

  @override
  State<ProprieteView> createState() => _MyFormState();
}

class _MyFormState extends State<ProprieteView> {
  final _formKey = GlobalKey<FormBuilderState>();
  final TextEditingController _textFieldController = TextEditingController();
  final List<FormBuilderTextField> _attributeFields = [];
  final Map<String, String> _attributeNames = {};
  late Future<List<FormBuilderTextField>> _attributesFuture;
  final List<Uint8List> _images = [];
  final _picker = ImagePicker();
  LatLng _location = LatLng(48 + 51 / 60 + 24 / 3600, 2 + 21 / 60 + 8 / 3600);
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    final organic = widget.initialOrganic;
    _location = LatLng(
      organic?.getLatitude() ?? _location.latitude,
      organic?.getLongitude() ?? _location.longitude,
    );
    _images.addAll(
      organic?.getImagesData()?.map(Uint8List.fromList) ?? const [],
    );
    final initialAttributes = organic?.getAttributes() ?? {};
    for (final entry in initialAttributes.entries) {
      if (_fixedAttributeNames.containsKey(entry.key)) continue;
      final attribute = entry.value;
      final fieldName = entry.key;
      _attributeNames[fieldName] = attribute.getName() ?? entry.key;
      _attributeFields.add(
        FormBuilderTextField(
          name: fieldName,
          initialValue: attribute.getValue()?.toString(),
          decoration: InputDecoration(labelText: _attributeNames[fieldName]),
        ),
      );
    }
    _attributesFuture = Future.value(_attributeFields);
  }

  static const _fixedAttributeNames = {
    'height': 'Hauteur',
    'diameter': 'Diamètre',
    'leaf_surface': 'Surface des feuilles',
  };

  @override
  void dispose() {
    _textFieldController.dispose();
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  void _onLocationChanged(String? value) {
    _locationUpdateTimer?.cancel();

    if (value == null || value.trim().isEmpty) {
      return;
    }

    _locationUpdateTimer = Timer(const Duration(milliseconds: 300), () {
      final coordinates = value.split(',');
      if (coordinates.length != 2) {
        return;
      }

      try {
        final location = _converterLatLng(
          coordinates[0].trim(),
          coordinates[1].trim(),
        );

        if (!mounted || location == _location) {
          return;
        }

        setState(() {
          _location = location;
        });
      } on FormatException {
        // La saisie peut être temporairement incomplète pendant la frappe.
      }
    });
  }

  Future<void> _addFromGallery() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      final mimeType = pickedFile.mimeType;
      if (mimeType == null || !mimeType.startsWith('image/')) {
        await showDialog<void>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Type de fichier incorrect'),
              content: const Text('Veuillez sélectionner une image.'),
              actions: <Widget>[
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
        return;
      }

      final bytes = await pickedFile.readAsBytes();
      if (!mounted) {
        return;
      }

      setState(() {
        _images.add(bytes);
      });
    }
  }

  Future<void> _addNewPhoto() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null && mounted) {
      final bytes = await pickedFile.readAsBytes();
      if (!mounted) {
        return;
      }

      setState(() {
        _images.add(bytes);
      });
    }
  }

  void _deletePhoto(int index) {
    if (index < 0 || index >= _images.length) {
      return;
    }

    setState(() {
      _images.removeAt(index);
    });
  }

  Widget _buildImages() {
    if (_images.isEmpty) {
      return const Center(child: Text('Aucune image choisie'));
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (var index = 0; index < _images.length; index++)
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_images[index], fit: BoxFit.cover),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Supprimer cette image',
                      onPressed: () => _deletePhoto(index),
                      icon: const Icon(Icons.delete, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<String?> _displayTextInputDialog(BuildContext context) async {
    _textFieldController.clear();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nom attribut'),
          content: TextField(
            controller: _textFieldController,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: "Insérer le nom de l'attribut",
            ),
          ),
          actions: <Widget>[
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('ANNULER'),
            ),
            ElevatedButton(
              onPressed: () {
                final label = _textFieldController.text.trim();
                if (label.isNotEmpty) {
                  Navigator.pop(context, label);
                }
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addNewTextField() async {
    final label = await _displayTextInputDialog(context);
    if (!mounted || label == null) {
      return;
    }

    var index = _attributeFields.length + 1;
    var fieldName = 'nature_$index';
    while (_attributeNames.containsKey(fieldName)) {
      fieldName = 'nature_${++index}';
    }
    final field = FormBuilderTextField(
      name: fieldName,
      decoration: InputDecoration(labelText: label),
    );

    setState(() {
      _attributeNames[field.name] = label;
      _attributeFields.add(field);
      _attributesFuture = Future.value(
        List<FormBuilderTextField>.unmodifiable(_attributeFields),
      );
    });
  }

  Widget _buildAttributeFields(
    AsyncSnapshot<List<FormBuilderTextField>> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return Center(child: Text('Erreur: ${snapshot.error}'));
    }

    final fields = snapshot.data ?? const <FormBuilderTextField>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final field in fields) ...[const SizedBox(height: 8), field],
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _addNewTextField,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter un attribut'),
        ),
      ],
    );
  }

  void _submitForm() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.saveAndValidate()) {
      return;
    }

    final values = formState.value;
    final name = (values['id'] as String).trim();
    final attributes = <String, AttributesOrganic>{};
    for (final entry in _fixedAttributeNames.entries) {
      _addAttribute(attributes, entry.key, entry.value, values[entry.key]);
    }
    for (final entry in _attributeNames.entries) {
      _addAttribute(attributes, entry.key, entry.value, values[entry.key]);
    }

    final locationText = values['localisation'] as String;
    final coordinates = locationText.split(',');
    final location = _converterLatLng(
      coordinates.first.trim(),
      coordinates.last.trim(),
    );
    final organic = Organic(
      name,
      location.longitude,
      location.latitude,
      widget.initialOrganic?.getImagesUrls(),
      widget.initialOrganic?.getMtgTrees(),
      attributes,
      imagesData: _images.map(Uint8List.fromList).toList(),
    );
    widget.onSubmit?.call(ProprieteResult(name: name, organic: organic));
    widget.onContinue(name);
  }

  void _addAttribute(
    Map<String, AttributesOrganic> attributes,
    String key,
    String label,
    Object? rawValue,
  ) {
    final value = rawValue?.toString().trim() ?? '';
    if (value.isEmpty) return;

    final intValue = int.tryParse(value);
    final doubleValue = double.tryParse(value);
    final parsedValue = intValue ?? doubleValue ?? value;
    final type = parsedValue is int
        ? MTGAttributeType.Int
        : parsedValue is double
        ? MTGAttributeType.double
        : MTGAttributeType.String;
    attributes[key] = AttributesOrganic(
      key,
      label,
      null,
      value: parsedValue,
      type: type,
    );
  }

  String _formatCoordinate(double value, {required bool latitude}) {
    final direction = latitude
        ? (value < 0 ? 'S' : 'N')
        : (value < 0 ? 'O' : 'E');
    final totalSeconds = (value.abs() * 3600).round();
    final degrees = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '$degrees°${minutes.toString().padLeft(2, '0')}\''
        '${seconds.toString().padLeft(2, '0')}"$direction';
  }

  String get _initialLocation =>
      '${_formatCoordinate(_location.latitude, latitude: true)}, '
      '${_formatCoordinate(_location.longitude, latitude: false)}';

  LatLng _converterLatLng(String latitude, String longitude) {
    final latitudeCoordinate = _parseDmsCoordinate(latitude, 'latitude');
    final longitudeCoordinate = _parseDmsCoordinate(longitude, 'longitude');

    return LatLng(latitudeCoordinate, longitudeCoordinate);
  }

  double _parseDmsCoordinate(String value, String coordinateName) {
    /*
    Permet de convertir une localisation de type 48°51\'24"N en valeur utilisé pour la classe LatLng(48.856667,...)
     */
    final numbers = RegExp(r'-?\d+')
        .allMatches(value)
        .map((match) => int.tryParse(match.group(0)!))
        .toList();
    final direction = RegExp(
      r'[NSEOW]',
      caseSensitive: false,
    ).firstMatch(value)?.group(0);

    if (numbers.length != 3 || direction == null) {
      throw FormatException(
        '$coordinateName doit être au format degrés°minutes\'secondes"direction.',
      );
    }

    final degrees = numbers[0]!;
    final minutes = numbers[1]!;
    final seconds = numbers[2]!;
    final normalizedDirection = direction.toUpperCase();
    final isLatitude =
        coordinateName == 'latitude' &&
        (normalizedDirection == 'N' || normalizedDirection == 'S');
    final isLongitude =
        coordinateName == 'longitude' &&
        (normalizedDirection == 'E' ||
            normalizedDirection == 'O' ||
            normalizedDirection == 'W');

    if ((!isLatitude && !isLongitude) ||
        degrees < 0 ||
        minutes < 0 ||
        minutes > 59 ||
        seconds < 0 ||
        seconds > 59 ||
        (coordinateName == 'latitude' && degrees > 90) ||
        (coordinateName == 'longitude' && degrees > 180) ||
        (coordinateName == 'latitude' &&
            degrees == 90 &&
            (minutes != 0 || seconds != 0)) ||
        (coordinateName == 'longitude' &&
            degrees == 180 &&
            (minutes != 0 || seconds != 0))) {
      throw FormatException('Coordonnée $coordinateName invalide: $value');
    }

    final decimalDegrees = degrees + minutes / 60 + seconds / 3600;
    final isNegative =
        normalizedDirection == 'S' ||
        normalizedDirection == 'O' ||
        normalizedDirection == 'W';

    return isNegative ? -decimalDegrees : decimalDegrees;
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
        padding: const EdgeInsets.all(32.0),
        child: FormBuilder(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16.0),
                FormBuilderTextField(
                  name: 'id',
                  initialValue:
                      widget.initialName ?? widget.initialOrganic?.getTag(),
                  decoration: const InputDecoration(
                    labelText: 'Nom',
                    hintText: 'Nom de la plante',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Le nom est obligatoire.'
                      : null,
                ),
                const SizedBox(height: 8),
                FormBuilderTextField(
                  name: 'height',
                  initialValue: widget.initialOrganic
                      ?.getAttribute('height')
                      ?.getValue()
                      ?.toString(),
                  decoration: const InputDecoration(labelText: 'Hauteur'),
                ),
                const SizedBox(height: 8),
                FormBuilderTextField(
                  name: 'diameter',
                  initialValue: widget.initialOrganic
                      ?.getAttribute('diameter')
                      ?.getValue()
                      ?.toString(),
                  decoration: const InputDecoration(labelText: 'Diamètre'),
                ),
                const SizedBox(height: 8),
                FormBuilderTextField(
                  name: 'leaf_surface',
                  initialValue: widget.initialOrganic
                      ?.getAttribute('leaf_surface')
                      ?.getValue()
                      ?.toString(),
                  decoration: const InputDecoration(
                    labelText: 'Surface des feuilles',
                  ),
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<FormBuilderTextField>>(
                  future: _attributesFuture,
                  builder: (context, snapshot) =>
                      _buildAttributeFields(snapshot),
                ),
                const SizedBox(height: 20.0),
                const Text(
                  'Ajouter des photos :',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1E1B4B),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _addFromGallery,
                        child: const Row(
                          children: [
                            Icon(Icons.add),
                            SizedBox(width: 5.0),
                            Text('Ajouter'),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 8.0),
                    ElevatedButton(
                      onPressed: _addNewPhoto,
                      child: Icon(Icons.photo_camera),
                    ),
                  ],
                ),
                const SizedBox(height: 8.0),
                _buildImages(),
                const SizedBox(height: 20.0),
                const Text(
                  'Ajouter la localisation GPS :',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1E1B4B),
                  ),
                ),
                const SizedBox(height: 8.0),
                MapScreen(position: _location),
                const SizedBox(height: 8.0),
                FormBuilderTextField(
                  name: 'localisation',
                  initialValue: _initialLocation,
                  onChanged: _onLocationChanged,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'La localisation est obligatoire.';
                    }
                    final coordinates = value.split(',');
                    if (coordinates.length != 2) {
                      return 'Saisissez latitude et longitude.';
                    }
                    try {
                      _converterLatLng(
                        coordinates[0].trim(),
                        coordinates[1].trim(),
                      );
                    } on FormatException {
                      return 'Format de coordonnées invalide.';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(labelText: 'Localisation'),
                ),
                const SizedBox(height: 20.0),
                ElevatedButton(
                  onPressed: _submitForm,
                  child: const Text('Continuer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
