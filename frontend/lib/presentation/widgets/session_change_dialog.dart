import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_timetable_repository.dart';
import '../../domain/entities/weekly_timetable.dart';
import '../../domain/usecases/calendar_occurrences.dart';
import 'planning_calendar.dart';

Future<void> showSessionChangeDialog(
  BuildContext context,
  ScheduledSession scheduled,
  DateTime focus,
  SupabaseTimetableRepository repository,
  Future<void> Function() onReload,
) async {
  final original = nextOccurrence(scheduled, focus, DateTime.now());
  final monday = dateInWeek(original, Weekday.monday);
  final kind = scheduled.session.kind.label;
  var day = scheduled.day;
  var hours = scheduled.hours;
  var room = scheduled.room.code;
  var scope = 'weekly';
  var cancelled = false;

  Future<Map<HourBlock, Set<String>>> loadSlots() =>
      repository.changeAvailability(
        sessionId: scheduled.id!,
        day: day,
        originalDate: scope == 'weekly' ? original : null,
      );
  late Future<Map<HourBlock, Set<String>>> slots = loadSlots();

  Widget dialog(BuildContext context, StateSetter update) {
    void refresh({Weekday? newDay, String? mode}) => update(() {
      day = newDay ?? day;
      scope = mode ?? scope;
      slots = loadSlots();
    });

    Widget buildForm(
      BuildContext context,
      AsyncSnapshot<Map<HourBlock, Set<String>>> snapshot,
    ) {
      final loading = snapshot.connectionState != ConnectionState.done;
      final available = loading
          ? const <HourBlock, Set<String>>{}
          : snapshot.data ?? {};
      final selected = available.containsKey(hours)
          ? hours
          : available.keys.firstOrNull;
      final rooms = available[selected] ?? const <String>{};
      final selectedRoom = rooms.contains(room) ? room : rooms.firstOrNull;
      return AlertDialog(
        scrollable: true,
        title: const Text('Modifier la séance'),
        content: SizedBox(
          width: 430,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${scheduled.session.moduleCode} · $kind'),
              const SizedBox(height: 16),
              if (!cancelled) ...[
                _scopeSelector(scope, (value) => refresh(mode: value)),
                const SizedBox(height: 6),
                Text(
                  scope == 'weekly'
                      ? 'Semaine du ${monday.day}/${monday.month}/${monday.year}'
                      : 'Modifie définitivement la séance après validation.',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Annuler la séance du ${original.day}/${original.month}/${original.year}',
                ),
                value: cancelled,
                onChanged: (value) => update(() => cancelled = value),
              ),
              if (!cancelled) ...[
                _choice(
                  'Nouveau jour',
                  day,
                  weekdays,
                  (d) => weekdayLabels[d]!,
                  (value) => refresh(newDay: value),
                ),
                if (loading)
                  const LinearProgressIndicator()
                else if (snapshot.hasError)
                  TextButton(
                    onPressed: () => refresh(),
                    child: const Text('Échec du chargement. Réessayer'),
                  )
                else if (selected == null || selectedRoom == null)
                  const Text(
                    'Aucun créneau disponible ce jour pour ce type de séance.',
                    style: TextStyle(color: Colors.red),
                  )
                else ...[
                  _choice(
                    'Nouvel horaire',
                    selected,
                    available.keys,
                    (h) => '${h.startHour}:00 - ${h.endHour}:00',
                    (value) => update(() => hours = value),
                  ),
                  _choice(
                    'Salle compatible ($kind)',
                    selectedRoom,
                    rooms,
                    (code) => code,
                    (value) => update(() => room = value),
                  ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: cancelled
                ? () => Navigator.pop(context, true)
                : selected == null || selectedRoom == null
                ? null
                : () {
                    hours = selected;
                    room = selectedRoom;
                    Navigator.pop(context, true);
                  },
            child: Text(
              cancelled
                  ? 'Appliquer l’annulation'
                  : scope == 'weekly'
                  ? 'Appliquer le changement'
                  : 'Envoyer pour validation',
            ),
          ),
        ],
      );
    }

    return FutureBuilder(future: slots, builder: buildForm);
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(builder: dialog),
  );
  if (confirmed != true || !context.mounted) return;
  if (cancelled) scope = 'weekly';
  void notify(String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  try {
    await repository.requestSessionChange(
      session: scheduled,
      scope: scope,
      originalDate: original,
      day: cancelled ? scheduled.day : day,
      hours: cancelled ? scheduled.hours : hours,
      roomCode: cancelled ? scheduled.room.code : room,
      cancelled: cancelled,
    );
  } catch (error) {
    notify(
      error is PostgrestException && error.code == 'P0001'
          ? error.message
          : 'Impossible d’envoyer la demande. Réessayez.',
    );
    return;
  }
  if (!context.mounted) return;
  notify(
    scope == 'weekly'
        ? 'Changement temporaire appliqué et élèves informés.'
        : 'Demande définitive envoyée à l’administration pour confirmation.',
  );
  await onReload();
}

Widget _choice<T extends Object>(
  String label,
  T value,
  Iterable<T> options,
  String Function(T) text,
  ValueChanged<T> onChanged,
) => DropdownButtonFormField<T>(
  key: ValueKey((label, value)),
  initialValue: value,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final option in options)
      DropdownMenuItem(value: option, child: Text(text(option))),
  ],
  onChanged: (next) {
    if (next != null) onChanged(next);
  },
);

Widget _scopeSelector(String scope, ValueChanged<String> onChanged) =>
    SegmentedButton<String>(
      segments: const [
        ButtonSegment(
          value: 'weekly',
          label: Text('Temporaire'),
          icon: Icon(Icons.today_outlined),
        ),
        ButtonSegment(
          value: 'permanent',
          label: Text('Définitif'),
          icon: Icon(Icons.event_repeat_outlined),
        ),
      ],
      selected: {scope},
      onSelectionChanged: (value) => onChanged(value.first),
    );
