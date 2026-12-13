import 'package:flutter/material.dart';
import '../../data/supabase_timetable_repository.dart';
import '../widgets/ump_logo.dart';

class AdminChangesPage extends StatefulWidget {
  const AdminChangesPage({super.key});
  @override
  State<AdminChangesPage> createState() => _AdminChangesPageState();
}

class _AdminChangesPageState extends State<AdminChangesPage> {
  final repository = SupabaseTimetableRepository();
  List<Map<String, dynamic>> changes = const [];
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try { changes = await repository.pendingChanges(); } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _review(Map<String, dynamic> change, bool approve) async {
    await repository.reviewChange(change['id'] as String, approve);
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: UmpCampusColors.pageBackground,
    appBar: AppBar(
      backgroundColor: UmpCampusColors.darkBrown,
      foregroundColor: Colors.white,
      title: const Text('Demandes de changement'),
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(24),
            children: changes.isEmpty
                ? [const Center(child: Text('Aucune demande en attente.'))]
                : [for (final change in changes) _card(change)],
          ),
  );

  Widget _card(Map<String, dynamic> change) {
    final session = change['timetable_sessions'] as Map<String, dynamic>? ?? const {};
    final title = session['module_title'] ?? session['module_code'] ?? 'Séance';
    return Card(
      child: ListTile(
        title: Text('$title · ${change['scope'] == 'permanent' ? 'Définitif' : 'Temporaire'}'),
        subtitle: Text('Salle proposée: ${change['room_code'] ?? '-'}'),
        trailing: Wrap(children: [
          IconButton(icon: const Icon(Icons.close, color: Colors.red), onPressed: () => _review(change, false)),
          IconButton(icon: const Icon(Icons.check, color: Colors.green), onPressed: () => _review(change, true)),
        ]),
      ),
    );
  }
}
