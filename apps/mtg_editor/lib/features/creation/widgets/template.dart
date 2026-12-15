import 'package:file_picker/file_picker.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mtg_editor/features/addon/notification_toast.dart';
import 'package:mtg_editor/features/parametres/screens/mytheme.dart';

class TemplateView extends StatefulWidget {
  final ValueChanged<String> onContinue;
  final Future<void> Function(PlatformFile file) onImport;

  const TemplateView({
    super.key,
    required this.onContinue,
    required this.onImport,
  });

  @override
  State<TemplateView> createState() => _MyFormState();
}

class _MyFormState extends State<TemplateView> {
  final _formKey = GlobalKey<FormBuilderState>();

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

  void _submitForm() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.saveAndValidate()) {
      return;
    }

    debugPrint('Échelle de la plante: ${formState.value['typeEchelle']}');
    widget.onContinue(formState.value['typeEchelle'] as String);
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
        padding: const EdgeInsets.all(16.0),
        child: FormBuilder(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16.0),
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
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(
                      color: Colors.purple,
                      width: 1.5,
                    ),
                  ),
                ),
                items: ['Plante', 'Axe', 'Phytomère']
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Vous devez entrer l’échelle en premier.'
                    : null,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: <Widget>[
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      color: cardColor,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: const Padding(
                        padding: EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Image(
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              image: NetworkImage(
                                'https://flutter.github.io/assets-for-api-docs/assets/widgets/owl.jpg',
                              ),
                            ),
                            SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Plante 1'),
                                Text('20/10/2026'),
                                Text('Montpellier'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20.0),
              ElevatedButton(
                onPressed: _importMTG,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.file_upload_outlined),
                    const SizedBox(width: 8),
                    const Text('Importer MTG'),
                  ],
                ),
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
    );
  }
}
