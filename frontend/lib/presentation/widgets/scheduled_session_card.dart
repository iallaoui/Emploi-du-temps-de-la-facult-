import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:flutter/material.dart';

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
    final module = session.moduleTitle ?? session.moduleCode;
    final teacher = session.teacherId == null
        ? 'Enseignant non attribué'
        : MockScolariteDataSource().profileFor(session.teacherId!)?.name ??
              session.teacherId!;
    final kind = switch (session.kind) {
      SessionKind.lecture => 'Cours',
      SessionKind.tutorial => 'TD',
      SessionKind.practical => 'TP',
    };
    final kindColor = switch (session.kind) {
      SessionKind.lecture => const Color(0xFF2864B7),
      SessionKind.tutorial => const Color(0xFF16805C),
      SessionKind.practical => const Color(0xFFE08700),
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
              color: kindColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.menu_book_outlined, color: kindColor),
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
                  '${session.programs.join(' + ')} · S${session.semester} · '
                  '$kind${session.kind == SessionKind.lecture ? '' : ' · ${session.group ?? group}'} · $teacher',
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
