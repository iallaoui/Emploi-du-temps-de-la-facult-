import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_frontend/data/auth/demo_auth_repository.dart';
import 'package:emploi_du_temps_frontend/data/supabase_timetable_repository.dart';
import 'package:emploi_du_temps_frontend/data/supabase_client.dart';
import 'package:emploi_du_temps_frontend/data/academic_calendar.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/scheduled_session_card.dart';
import '../widgets/ump_logo.dart';

class ProfessorAgendaPage extends StatefulWidget {
  const ProfessorAgendaPage({super.key});

  @override
  State<ProfessorAgendaPage> createState() => _ProfessorAgendaPageState();
}

class _ProfessorAgendaPageState extends State<ProfessorAgendaPage> {
  static const _weekdayLabels = {
    Weekday.monday: 'Lundi',
    Weekday.tuesday: 'Mardi',
    Weekday.wednesday: 'Mercredi',
    Weekday.thursday: 'Jeudi',
    Weekday.friday: 'Vendredi',
    Weekday.saturday: 'Samedi',
  };
  static const _weekdays = [
    Weekday.monday,
    Weekday.tuesday,
    Weekday.wednesday,
    Weekday.thursday,
    Weekday.friday,
  ];

  final _timetableRepository = SupabaseTimetableRepository();
  List<ScheduledSession>? _schedule;
  bool _loading = true;
  String _selectedTeacherId =
      MockScolariteDataSource.assignments.first.teacherId;
  Weekday _selectedDay = Weekday.monday;
  bool _weeklyView = true;
  RealtimeChannel? _timetableChannel;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final profile = DemoAuthRepository.instance.currentProfile;
    if (profile?.isProfessor == true) {
      _selectedTeacherId = profile!.accountId;
    }
    _loadSchedule();
    _timetableChannel = supabase
        .channel('professor-timetable-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'timetable_sessions',
          callback: (_) => _loadSchedule(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    if (_timetableChannel != null) supabase.removeChannel(_timetableChannel!);
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    try {
      final schedule = await _timetableRepository.sessions();
      if (!mounted) return;
      setState(() {
        _schedule = schedule;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _schedule = const [];
        _loading = false;
      });
    }
  }

  String get _selectedTeacherName =>
      MockScolariteDataSource().profileFor(_selectedTeacherId)?.name ??
      _selectedTeacherId;

  List<ScheduledSession> get _sessions => (_schedule ?? []).where((scheduled) {
    return scheduled.session.teacherId == _selectedTeacherId &&
        AcademicCalendar.semesterIsActive(
          scheduled.session.semester,
          DateTime.now(),
        ) &&
        (_weeklyView || scheduled.day == _selectedDay);
  }).toList();

  Future<void> _requestChange(ScheduledSession scheduled) async {
    var selectedDay = scheduled.day;
    var selectedHours = scheduled.hours;
    var selectedRoom = scheduled.room;
    var scope = 'weekly';
    String? availabilityMessage;

    final changed = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final availableRooms = MockScolariteDataSource.rooms
              .where(
                (room) =>
                    roomSupportsSession(room.kind, scheduled.session.kind),
              )
              .where(
                (room) => _isRoomAvailable(
                  room.code,
                  selectedDay,
                  selectedHours,
                  scheduled,
                ),
              )
              .toList();
          final isAvailable = availableRooms.any(
            (room) => room.code == selectedRoom.code,
          );
          if (!isAvailable && availableRooms.isNotEmpty) {
            selectedRoom = availableRooms.first;
          }
          return AlertDialog(
            title: const Text('Modifier la séance'),
            content: SizedBox(
              width: 430,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${scheduled.session.moduleCode} · ${_kindLabel(scheduled.session.kind)}',
                  ),
                  const SizedBox(height: 16),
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
                    onSelectionChanged: (value) =>
                        setDialogState(() => scope = value.first),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      scope == 'weekly'
                          ? 'يطبق غير على هاد الأسبوع.'
                          : 'يبدل الحصة بشكل دائم.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Weekday>(
                    initialValue: selectedDay,
                    decoration: const InputDecoration(
                      labelText: 'Nouveau jour',
                    ),
                    items: [
                      for (final day in _weekdays)
                        DropdownMenuItem(
                          value: day,
                          child: Text(_weekdayLabels[day]!),
                        ),
                    ],
                    onChanged: (value) => setDialogState(() {
                      if (value != null) selectedDay = value;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<HourBlock>(
                    initialValue: selectedHours,
                    decoration: const InputDecoration(
                      labelText: 'Nouvel horaire',
                    ),
                    items: [
                      for (final hours in campusHourBlocks)
                        DropdownMenuItem(
                          value: hours,
                          child: Text(
                            '${hours.startHour}:00 - ${hours.endHour}:00',
                          ),
                        ),
                    ],
                    onChanged: (value) => setDialogState(() {
                      if (value != null) selectedHours = value;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRoom.code,
                    decoration: InputDecoration(
                      labelText:
                          'Salle compatible (${_kindLabel(scheduled.session.kind)})',
                    ),
                    items: [
                      for (final room in availableRooms)
                        DropdownMenuItem(
                          value: room.code,
                          child: Text(room.code),
                        ),
                    ],
                    onChanged: (value) => setDialogState(() {
                      final room = availableRooms.where((r) => r.code == value);
                      if (room.isNotEmpty) selectedRoom = room.first;
                    }),
                  ),
                  if (availableRooms.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'ما كايناش قاعة متاحة لهاد النوع والوقت.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  if (availabilityMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        availabilityMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop<String>(dialogContext),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: availableRooms.isEmpty
                    ? null
                    : () {
                        if (!_isRoomAvailable(
                          selectedRoom.code,
                          selectedDay,
                          selectedHours,
                          scheduled,
                        )) {
                          setDialogState(
                            () => availabilityMessage =
                                'هاد القاعة عامرة فهاد النهار والساعة.',
                          );
                          return;
                        }
                        Navigator.pop(dialogContext, scope);
                      },
                child: const Text('Proposer le changement'),
              ),
            ],
          );
        },
      ),
    );
    if (changed != null && mounted) {
      try {
        await _timetableRepository.requestSessionChange(
          session: scheduled,
          scope: changed,
          day: selectedDay,
          hours: selectedHours,
          roomCode: selectedRoom.code,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              changed == 'weekly'
                  ? 'Demande temporaire envoyée.'
                  : 'Demande définitive envoyée à l’administration pour confirmation.',
            ),
          ),
        );
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d’envoyer la demande.')),
        );
      }
    }
  }

  bool _isRoomAvailable(
    String roomCode,
    Weekday day,
    HourBlock hours,
    ScheduledSession current,
  ) => !(_schedule ?? []).any((other) {
    if (identical(other, current) ||
        other.day != day ||
        other.room.code != roomCode) {
      return false;
    }
    return other.hours.startHour < hours.endHour &&
        hours.startHour < other.hours.endHour;
  });

  String _kindLabel(SessionKind kind) => switch (kind) {
    SessionKind.lecture => 'Cours',
    SessionKind.tutorial => 'TD',
    SessionKind.practical => 'TP',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Mon agenda professeur'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 18),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else if (_schedule == null)
                  _buildEmptyState('Impossible de générer les séances.')
                else
                  _buildAgenda(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Séances qui me sont attribuées',
            style: TextStyle(
              color: UmpCampusColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Voici uniquement vos cours, TD et TP attribués.',
            style: TextStyle(color: UmpCampusColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 18),
          TextFormField(
            initialValue: _selectedTeacherName,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Professeur',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Données de démonstration',
            style: TextStyle(
              color: UmpCampusColors.textMuted,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgenda() {
    final sessions = _sessions;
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedTeacherName,
                    style: const TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${sessions.length} séances',
                    style: const TextStyle(color: UmpCampusColors.textMuted),
                  ),
                ],
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('Semaine'),
                    icon: Icon(Icons.view_week_outlined),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('Jour'),
                    icon: Icon(Icons.today_outlined),
                  ),
                ],
                selected: {_weeklyView},
                onSelectionChanged: (selection) =>
                    setState(() => _weeklyView = selection.first),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TableCalendar<ScheduledSession>(
            locale: 'fr_FR',
            firstDay: AcademicCalendar.schoolYearStart(DateTime.now()),
            lastDay: AcademicCalendar.schoolYearEnd(DateTime.now()),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => _selectedDate != null && isSameDay(_selectedDate, day),
            eventLoader: (day) => _sessionsForDate(day),
            onDaySelected: (day, focused) {
              setState(() {
                _selectedDate = day;
                _focusedDay = focused;
                _weeklyView = false;
                if (day.weekday <= DateTime.friday) _selectedDay = Weekday.values[day.weekday - 1];
              });
            },
            onPageChanged: (day) => _focusedDay = day,
            calendarFormat: _weeklyView ? CalendarFormat.week : CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.monday,
            rowHeight: 42,
            daysOfWeekHeight: 24,
            sixWeekMonthsEnforced: false,
            headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
            calendarStyle: const CalendarStyle(
              defaultTextStyle: TextStyle(color: UmpCampusColors.textPrimary),
              weekendTextStyle: TextStyle(color: UmpCampusColors.textMuted),
              markerDecoration: BoxDecoration(color: UmpCampusColors.accentOrange, shape: BoxShape.circle),
            ),
            ),
          if (!_weeklyView) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<Weekday>(
              initialValue: _selectedDay,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Jour à afficher',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final day in _weekdays)
                  DropdownMenuItem(
                    value: day,
                    child: Text(_weekdayLabels[day]!),
                  ),
              ],
              onChanged: (day) {
                if (day != null) setState(() => _selectedDay = day);
              },
            ),
          ],
          const SizedBox(height: 18),
          if (sessions.isEmpty)
            _buildEmptyState('Aucune séance pour ce professeur.')
          else
            for (final day in _weekdays)
              if (sessions.any((session) => session.day == day)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 8),
                  child: Text(
                    _weekdayLabels[day]!,
                    style: const TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                for (final session in sessions.where(
                  (session) => session.day == day,
                )) ...[
                  ScheduledSessionCard(
                    scheduled: session,
                    group:
                        session.session.group ??
                        session.session.programs.join(' + '),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => _requestChange(session),
                      icon: const Icon(Icons.edit_calendar_outlined),
                      label: const Text('Modifier la séance'),
                    ),
                  ),
                ],
              ],
        ],
      ),
    );
  }

  List<ScheduledSession> _sessionsForDate(DateTime day) {
    if (day.weekday > DateTime.friday) return const [];
    final weekday = Weekday.values[day.weekday - 1];
    return _sessions.where((session) => session.day == weekday).toList();
  }

  Widget _buildResponsiveWeekCalendar() {
    final monday = _focusedDay.subtract(Duration(days: _focusedDay.weekday - 1));
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = monday.add(Duration(days: index));
          final sessions = _sessionsForDate(date);
          final selected = _selectedDate != null && isSameDay(_selectedDate, date);
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              _selectedDate = date;
              _focusedDay = date;
              _weeklyView = false;
              if (date.weekday <= DateTime.saturday) _selectedDay = Weekday.values[date.weekday - 1];
            }),
            child: Container(
              width: 66,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(color: selected ? UmpCampusColors.darkBrown : UmpCampusColors.iconBadgeBg, borderRadius: BorderRadius.circular(12)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(_weekdayShort[index], style: TextStyle(color: selected ? Colors.white : UmpCampusColors.textMuted, fontSize: 11)),
                Text('${date.day}', style: TextStyle(color: selected ? Colors.white : UmpCampusColors.textPrimary, fontWeight: FontWeight.w800)),
                Text('${sessions.length}', style: TextStyle(color: selected ? Colors.white : UmpCampusColors.accentOrange, fontSize: 10)),
              ]),
            ),
          );
        },
      ),
    );
  }

  static const _weekdayShort = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

  Widget _buildEmptyState(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        message,
        style: const TextStyle(color: UmpCampusColors.textMuted),
      ),
    );
  }
}
