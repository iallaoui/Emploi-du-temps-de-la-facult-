import 'package:emploi_du_temps_de_la_faculte/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/entities/weekly_timetable.dart';
import 'package:material_ui/material_ui.dart';

import 'ump_logo.dart';

class ScheduledSessionCard extends StatelessWidget {
  const ScheduledSessionCard({
    required this.scheduled,
    required this.group,
    super.key,
  });

  final ScheduledSession scheduled;
  final String group;

  @override
  Widget build(BuildContext context) {
    final session = scheduled.session;
    final module =
        MockScolariteDataSource.catalog[session.moduleCode]?.title ??
        session.moduleCode;
    final teacher = session.teacherId == null
        ? 'Enseignant non attribué'
        : MockScolariteDataSource().profileFor(session.teacherId!)?.name ??
              session.teacherId!;
    final kind = switch (session.kind) {
      SessionKind.lecture => 'Cours',
      SessionKind.tutorial => 'TD',
      SessionKind.practical => 'TP',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: UmpCampusColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: UmpCampusColors.iconBadgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              color: UmpCampusColors.accentOrange,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module,
                  style: const TextStyle(
                    color: UmpCampusColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$kind · ${session.group ?? group} · $teacher',
                  style: const TextStyle(
                    color: UmpCampusColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${scheduled.hours.startHour}:00–${scheduled.hours.endHour}:00',
                style: const TextStyle(
                  color: UmpCampusColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                scheduled.room.code,
                style: const TextStyle(
                  color: UmpCampusColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
