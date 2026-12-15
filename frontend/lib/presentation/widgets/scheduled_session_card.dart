import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:material_ui/material_ui.dart';

import 'ump_logo.dart';

class ScheduledSessionCard extends StatelessWidget {
  const ScheduledSessionCard({required this.scheduled, super.key});

  final ScheduledSession scheduled;

  @override
  Widget build(BuildContext context) {
    final session = scheduled.session;
    final module = session.moduleTitle ?? session.moduleCode;
    final teacher = session.teacherId == null
        ? 'Enseignant non attribué'
        : scheduled.teacherName ?? session.teacherId!;
    final kindColor = switch (session.kind) {
      SessionKind.lecture => const Color(0xFF2864B7),
      SessionKind.tutorial => const Color(0xFF16805C),
      SessionKind.practical => const Color(0xFFE08700),
    };
    final isTemporary =
        scheduled.effectiveDate != null && !scheduled.temporaryOriginal;
    final isTemporaryOriginal = scheduled.temporaryOriginal;
    final isCancelled = scheduled.cancelled;
    final statusColor = isCancelled || isTemporaryOriginal
        ? Colors.grey.shade700
        : isTemporary
        ? const Color(0xFFC43D3D)
        : UmpCampusColors.cardBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCancelled || isTemporaryOriginal
            ? Colors.grey.shade100
            : isTemporary
            ? const Color(0xFFFFF3F1)
            : UmpCampusColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTemporaryOriginal ? Colors.grey : statusColor,
          width: isTemporary || isTemporaryOriginal || isCancelled ? 1.6 : 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth <
              220 + MediaQuery.textScalerOf(context).scale(140);
          final icon = Container(
            width: compact ? 30 : 52,
            height: compact ? 30 : 52,
            decoration: BoxDecoration(
              color: kindColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCancelled
                  ? Icons.event_busy_outlined
                  : isTemporary
                  ? Icons.schedule
                  : Icons.menu_book_outlined,
              size: compact ? 18 : 24,
              color: isCancelled || isTemporaryOriginal
                  ? Colors.grey
                  : kindColor,
            ),
          );
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    module,
                    style: TextStyle(
                      color: isCancelled
                          ? Colors.grey.shade700
                          : UmpCampusColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      decoration: isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (isTemporary || isTemporaryOriginal || isCancelled)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isCancelled
                            ? 'Annulée'
                            : isTemporaryOriginal
                            ? 'Ancienne séance'
                            : 'Temporaire',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  session.programs.join(' + '),
                  'S${session.semester}',
                  session.kind.label,
                  if (session.kind != SessionKind.lecture &&
                      session.group != null)
                    session.group!,
                  if (!compact) teacher,
                ].join(' · '),
                style: const TextStyle(
                  color: UmpCampusColors.textMuted,
                  fontSize: 12,
                ),
              ),
              if (compact)
                Text(
                  teacher,
                  style: const TextStyle(
                    color: UmpCampusColors.textMuted,
                    fontSize: 12,
                  ),
                ),
            ],
          );
          final time = Text(
            '${scheduled.hours.startHour}:00–${scheduled.hours.endHour}:00',
            style: const TextStyle(
              color: UmpCampusColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          );
          final room = Text(
            scheduled.room.code,
            style: const TextStyle(
              color: UmpCampusColors.textMuted,
              fontSize: 12,
            ),
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [icon, time, room],
                ),
                const SizedBox(height: 8),
                details,
              ],
            );
          }
          return Row(
            children: [
              icon,
              const SizedBox(width: 14),
              Expanded(child: details),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [time, const SizedBox(height: 4), room],
              ),
            ],
          );
        },
      ),
    );
  }
}
