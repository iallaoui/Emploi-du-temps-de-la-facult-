import '../widgets/change_review_card.dart';
import 'package:material_ui/material_ui.dart';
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
  late final VoidCallback _stopWatching;

  @override
  void initState() {
    super.initState();
    _load();
    _stopWatching = repository.watch(
      'admin-change-requests-live',
      _load,
      requestsOnly: true,
    );
  }

  @override
  void dispose() {
    _stopWatching();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      changes = await repository.pendingChanges();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chargement des demandes impossible.')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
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
                : [
                    for (final change in changes)
                      ChangeReviewCard(
                        key: ValueKey(change["id"]),
                        change: change,
                        onReviewed: _load,
                      ),
                  ],
          ),
  );
}
