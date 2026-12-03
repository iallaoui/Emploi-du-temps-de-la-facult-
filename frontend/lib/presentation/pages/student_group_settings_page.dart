import 'package:emploi_du_temps_de_la_faculte/data/datasources/mock_scolarite_data_source.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/student_group_preferences.dart';
import '../widgets/ump_logo.dart';

class StudentGroupSettingsPage extends StatefulWidget {
  const StudentGroupSettingsPage({super.key});

  @override
  State<StudentGroupSettingsPage> createState() =>
      _StudentGroupSettingsPageState();
}

class _StudentGroupSettingsPageState extends State<StudentGroupSettingsPage> {
  final _preferences = StudentGroupPreferences();
  String _programCode = MockScolariteDataSource.programs.first.code;
  String _groupCode = MockScolariteDataSource.programs.first.groups.first;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSaved = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSelection();
  }

  Future<void> _loadSelection() async {
    try {
      final selection = await _preferences.load();
      if (!mounted) return;
      setState(() {
        _programCode = selection.programCode;
        _groupCode = selection.groupCode;
        _isLoading = false;
      });
    } on PlatformException {
      _showLoadError();
    } on MissingPluginException {
      _showLoadError();
    }
  }

  void _showLoadError() {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage =
          'Impossible de charger les préférences enregistrées. '
          'Vous pouvez choisir un groupe et réessayer.';
    });
  }

  Future<void> _saveSelection() async {
    setState(() {
      _isSaving = true;
      _isSaved = false;
      _errorMessage = null;
    });

    var saved = false;
    try {
      saved = await _preferences.save(_programCode, _groupCode);
    } on PlatformException {
      _errorMessage =
          'Une erreur est survenue pendant l’enregistrement du groupe.';
    } on MissingPluginException {
      _errorMessage =
          'Le stockage local est indisponible dans cet environnement.';
    }

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isSaved = saved;
      if (!saved && _errorMessage == null) {
        _errorMessage = 'Le groupe n’a pas pu être enregistré.';
      }
    });
  }

  void _selectProgram(String? code) {
    if (code == null) return;
    final program = MockScolariteDataSource.programs.firstWhere(
      (candidate) => candidate.code == code,
    );
    setState(() {
      _programCode = code;
      _groupCode = program.groups.first;
      _isSaved = false;
      _errorMessage = null;
    });
  }

  void _selectGroup(String? code) {
    if (code == null) return;
    setState(() {
      _groupCode = code;
      _isSaved = false;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final program = MockScolariteDataSource.programs.firstWhere(
      (candidate) => candidate.code == _programCode,
    );

    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Filière & Groupe'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildIntroduction(),
                const SizedBox(height: 20),
                _buildSelection(program),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mon groupe',
            style: TextStyle(
              color: UmpCampusColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Sélectionnez votre filière et votre groupe de TD/TP. '
            'Votre choix sera enregistré dans ce navigateur et repris '
            'automatiquement par le générateur.',
            style: TextStyle(color: UmpCampusColors.textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildSelection(CampusProgram program) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _programCode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filière',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final option in MockScolariteDataSource.programs)
                DropdownMenuItem(value: option.code, child: Text(option.name)),
            ],
            onChanged: _isLoading ? null : _selectProgram,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: ValueKey(_programCode),
            initialValue: _groupCode,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Groupe',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final group in program.groups)
                DropdownMenuItem(value: group, child: Text(group)),
            ],
            onChanged: _isLoading ? null : _selectGroup,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_isSaved) ...[
            const SizedBox(height: 14),
            Text(
              'Groupe enregistré : $_groupCode',
              style: const TextStyle(
                color: Color(0xFF28734A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _isLoading || _isSaving ? null : _saveSelection,
              style: FilledButton.styleFrom(
                backgroundColor: UmpCampusColors.darkBrown,
                foregroundColor: Colors.white,
              ),
              icon: Icon(
                _isLoading
                    ? Icons.hourglass_top
                    : _isSaving
                    ? Icons.sync
                    : Icons.save_outlined,
              ),
              label: Text(
                _isLoading
                    ? 'Chargement...'
                    : _isSaving
                    ? 'Enregistrement...'
                    : 'Enregistrer mon groupe',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
