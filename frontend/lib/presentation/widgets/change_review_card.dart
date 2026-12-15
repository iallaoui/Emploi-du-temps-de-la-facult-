import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_timetable_repository.dart';

class ChangeReviewCard extends StatefulWidget {
  const ChangeReviewCard({
    super.key,
    required this.change,
    required this.onReviewed,
  });
  final Map<String, dynamic> change;
  final VoidCallback onReviewed;
  @override
  State<ChangeReviewCard> createState() => _ChangeReviewCardState();
}

class _ChangeReviewCardState extends State<ChangeReviewCard> {
  bool saving = false;
  Future<void> review(bool approve) async {
    if (saving) return;
    setState(() => saving = true);
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await SupabaseTimetableRepository().reviewChange(
        widget.change['id'] as String,
        approve,
      );
      message = approve ? 'Changement confirmé.' : 'Changement refusé.';
      if (mounted) widget.onReviewed();
    } on PostgrestException catch (error) {
      message = error.code == 'P0001'
          ? error.message
          : 'Impossible de traiter la demande.';
    } catch (_) {
      message = 'Impossible de traiter la demande. Vérifiez votre connexion.';
    } finally {
      if (mounted) setState(() => saving = false);
    }
    if (messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final change = widget.change;
    final session = change['timetable_sessions'] as Map? ?? const {};
    final day = change['weekday'] as int?;
    const days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];
    final details = [
      if (day != null && day > 0 && day <= days.length) days[day - 1],
      if (change['starts_at'] != null && change['ends_at'] != null)
        "${change['starts_at'].toString().substring(0, 5)} – ${change['ends_at'].toString().substring(0, 5)}",
      if (change['room_code'] != null) change['room_code'],
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${session['module_title'] ?? session['module_code'] ?? 'Séance'} · ${change['scope'] == 'permanent' ? 'Définitif' : 'Temporaire'}",
                ),
                Text(details.join(' · ')),
              ],
            ),
            if (saving)
              const CircularProgressIndicator()
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Refuser',
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => review(false),
                  ),
                  IconButton(
                    tooltip: 'Confirmer',
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => review(true),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
