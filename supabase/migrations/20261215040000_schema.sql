-- Catalogue, emplois du temps et historique des changements.

CREATE TABLE public.timetable_session_changes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    timetable_session_id uuid NOT NULL,
    scope text NOT NULL,
    affected_date date,
    room_code text,
    starts_at time,
    ends_at time,
    reason text DEFAULT '' NOT NULL,
    created_by uuid DEFAULT auth.uid() NOT NULL,
    created_at timestamptz DEFAULT statement_timestamp() NOT NULL,
    status text DEFAULT 'pending' NOT NULL,
    reviewed_by uuid,
    reviewed_at timestamptz,
    weekday smallint,
    cancelled boolean DEFAULT false NOT NULL,
    original_date date,
    CONSTRAINT timetable_session_changes_check CHECK ((((scope = 'weekly') AND (affected_date IS NOT NULL)) OR ((scope = 'permanent') AND (affected_date IS NULL)))),
    CONSTRAINT timetable_session_changes_check1 CHECK ((((starts_at IS NULL) AND (ends_at IS NULL)) OR ((starts_at IS NOT NULL) AND (ends_at IS NOT NULL) AND (ends_at > starts_at)))),
    CONSTRAINT timetable_session_changes_scope_check CHECK (scope IN ('permanent', 'weekly')),
    CONSTRAINT timetable_session_changes_status_check CHECK (status IN ('pending', 'approved', 'rejected')),
    CONSTRAINT timetable_session_changes_weekday_check CHECK (weekday BETWEEN 1 AND 6),
    CONSTRAINT weekly_original_date CHECK (((scope = 'weekly') = (original_date IS NOT NULL))),
    CONSTRAINT timetable_session_changes_pkey PRIMARY KEY (id)
);

CREATE TABLE public.timetable_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    timetable_id uuid NOT NULL,
    program_codes text[] NOT NULL,
    group_code text,
    module_code text NOT NULL,
    professor_code text,
    room_code text NOT NULL,
    kind text NOT NULL,
    weekday smallint NOT NULL,
    starts_at time NOT NULL,
    ends_at time NOT NULL,
    status text DEFAULT 'scheduled' NOT NULL,
    created_at timestamptz DEFAULT statement_timestamp() NOT NULL,
    updated_at timestamptz DEFAULT statement_timestamp() NOT NULL,
    semester_number smallint,
    module_title text,
    CONSTRAINT timetable_sessions_check CHECK (ends_at > starts_at),
    CONSTRAINT timetable_sessions_kind_check CHECK (kind IN ('lecture', 'tutorial', 'practical')),
    CONSTRAINT timetable_sessions_module_code_check CHECK ((btrim(module_code) <> '')),
    CONSTRAINT timetable_sessions_program_codes_check CHECK ((cardinality(program_codes) > 0)),
    CONSTRAINT timetable_sessions_semester_check CHECK (semester_number BETWEEN 1 AND 6),
    CONSTRAINT timetable_sessions_status_check CHECK (status IN ('scheduled', 'cancelled')),
    CONSTRAINT timetable_sessions_weekday_check CHECK (weekday BETWEEN 1 AND 6),
    CONSTRAINT timetable_sessions_pkey PRIMARY KEY (id)
);

CREATE TABLE public.demo_professors (
    code text NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    CONSTRAINT demo_professors_pkey PRIMARY KEY (code)
);

CREATE TABLE public.demo_students (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    apogee text NOT NULL,
    email text NOT NULL,
    demo_password text,
    program_code text NOT NULL,
    semester_number smallint NOT NULL,
    group_code text NOT NULL,
    academic_year text DEFAULT '2026-2027' NOT NULL,
    active boolean DEFAULT true NOT NULL,
    study_year smallint GENERATED ALWAYS AS (((semester_number + 1) / 2)) STORED,
    CONSTRAINT demo_students_semester_number_check CHECK (semester_number BETWEEN 1 AND 6),
    CONSTRAINT demo_students_apogee_key UNIQUE (apogee),
    CONSTRAINT demo_students_email_key UNIQUE (email),
    CONSTRAINT demo_students_pkey PRIMARY KEY (id)
);

CREATE TABLE public.module_teaching_assignments (
    program_code text NOT NULL,
    semester_number smallint NOT NULL,
    module_code text NOT NULL,
    professor_code text NOT NULL,
    CONSTRAINT module_teaching_assignments_pkey PRIMARY KEY (program_code, semester_number, module_code)
);

CREATE TABLE public.program_semesters (
    program_code text NOT NULL,
    semester_number smallint NOT NULL,
    study_year smallint GENERATED ALWAYS AS (((semester_number + 1) / 2)) STORED,
    period text GENERATED ALWAYS AS (
CASE
    WHEN (((semester_number) % 2) = 1) THEN 'autumn'
    ELSE 'spring'
END) STORED,
    CONSTRAINT program_semesters_semester_number_check CHECK (semester_number BETWEEN 1 AND 6),
    CONSTRAINT program_semesters_pkey PRIMARY KEY (program_code, semester_number)
);

CREATE TABLE public.programs (
    code text NOT NULL,
    name text NOT NULL,
    CONSTRAINT programs_pkey PRIMARY KEY (code)
);

CREATE TABLE public.rooms (
    code text NOT NULL,
    kind text NOT NULL,
    CONSTRAINT rooms_kind_check CHECK (kind IN ('amphitheater', 'classroom', 'lab', 'tutorialRoom')),
    CONSTRAINT rooms_pkey PRIMARY KEY (code)
);

CREATE TABLE public.semester_modules (
    program_code text NOT NULL,
    semester_number smallint NOT NULL,
    module_code text NOT NULL,
    title text NOT NULL,
    lectures_per_week smallint NOT NULL,
    tutorials_per_week smallint NOT NULL,
    practicals_per_week smallint NOT NULL,
    CONSTRAINT semester_modules_lectures_per_week_check CHECK (lectures_per_week >= 0),
    CONSTRAINT semester_modules_practicals_per_week_check CHECK (practicals_per_week >= 0),
    CONSTRAINT semester_modules_tutorials_per_week_check CHECK (tutorials_per_week >= 0),
    CONSTRAINT semester_modules_pkey PRIMARY KEY (program_code, semester_number, module_code)
);

CREATE TABLE public.timetable_notification_reads (
    user_id uuid DEFAULT auth.uid() NOT NULL,
    notification_id uuid NOT NULL,
    read_at timestamptz DEFAULT now() NOT NULL,
    CONSTRAINT timetable_notification_reads_pkey PRIMARY KEY (user_id, notification_id)
);

CREATE TABLE public.timetable_notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    timetable_session_id uuid NOT NULL,
    change_id uuid,
    scope text NOT NULL,
    title text NOT NULL,
    message text NOT NULL,
    created_at timestamptz DEFAULT statement_timestamp() NOT NULL,
    audience text DEFAULT 'students' NOT NULL,
    CONSTRAINT timetable_notifications_audience_check CHECK (audience IN ('students', 'admin', 'all')),
    CONSTRAINT timetable_notifications_message_check CHECK (((char_length(message) >= 1) AND (char_length(message) <= 2000))),
    CONSTRAINT timetable_notifications_scope_check CHECK (scope IN ('permanent', 'weekly')),
    CONSTRAINT timetable_notifications_title_check CHECK (((char_length(title) >= 1) AND (char_length(title) <= 140))),
    CONSTRAINT timetable_notifications_change_id_key UNIQUE (change_id),
    CONSTRAINT timetable_notifications_pkey PRIMARY KEY (id)
);

CREATE TABLE public.timetables (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    created_by uuid DEFAULT auth.uid() NOT NULL,
    created_at timestamptz DEFAULT statement_timestamp() NOT NULL,
    CONSTRAINT timetables_name_check CHECK ((btrim(name) <> '')),
    CONSTRAINT timetables_pkey PRIMARY KEY (id)
);

ALTER TABLE public.demo_students
    ADD CONSTRAINT demo_students_program_code_fkey FOREIGN KEY (program_code) REFERENCES public.programs(code);
ALTER TABLE public.module_teaching_assignments
    ADD CONSTRAINT module_teaching_assignments_professor_code_fkey FOREIGN KEY (professor_code) REFERENCES public.demo_professors(code);
ALTER TABLE public.module_teaching_assignments
    ADD CONSTRAINT module_teaching_assignments_program_code_semester_number_m_fkey FOREIGN KEY (program_code, semester_number, module_code) REFERENCES public.semester_modules(program_code, semester_number, module_code) ON DELETE CASCADE;
ALTER TABLE public.program_semesters
    ADD CONSTRAINT program_semesters_program_code_fkey FOREIGN KEY (program_code) REFERENCES public.programs(code);
ALTER TABLE public.semester_modules
    ADD CONSTRAINT semester_modules_program_code_semester_number_fkey FOREIGN KEY (program_code, semester_number) REFERENCES public.program_semesters(program_code, semester_number);
ALTER TABLE public.timetable_notification_reads
    ADD CONSTRAINT timetable_notification_reads_notification_id_fkey FOREIGN KEY (notification_id) REFERENCES public.timetable_notifications(id) ON DELETE CASCADE;
ALTER TABLE public.timetable_notification_reads
    ADD CONSTRAINT timetable_notification_reads_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.timetable_notifications
    ADD CONSTRAINT timetable_notifications_change_id_fkey FOREIGN KEY (change_id) REFERENCES public.timetable_session_changes(id) ON DELETE CASCADE;
ALTER TABLE public.timetable_notifications
    ADD CONSTRAINT timetable_notifications_timetable_session_id_fkey FOREIGN KEY (timetable_session_id) REFERENCES public.timetable_sessions(id) ON DELETE CASCADE;
ALTER TABLE public.timetable_session_changes
    ADD CONSTRAINT timetable_session_changes_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public.timetable_session_changes
    ADD CONSTRAINT timetable_session_changes_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES auth.users(id);
ALTER TABLE public.timetable_session_changes
    ADD CONSTRAINT timetable_session_changes_room_code_fkey FOREIGN KEY (room_code) REFERENCES public.rooms(code);
ALTER TABLE public.timetable_session_changes
    ADD CONSTRAINT timetable_session_changes_timetable_session_id_fkey FOREIGN KEY (timetable_session_id) REFERENCES public.timetable_sessions(id) ON DELETE CASCADE;
ALTER TABLE public.timetable_sessions
    ADD CONSTRAINT timetable_sessions_professor_code_fkey FOREIGN KEY (professor_code) REFERENCES public.demo_professors(code);
ALTER TABLE public.timetable_sessions
    ADD CONSTRAINT timetable_sessions_room_code_fkey FOREIGN KEY (room_code) REFERENCES public.rooms(code);
ALTER TABLE public.timetable_sessions
    ADD CONSTRAINT timetable_sessions_timetable_id_fkey FOREIGN KEY (timetable_id) REFERENCES public.timetables(id) ON DELETE CASCADE;
ALTER TABLE public.timetables
    ADD CONSTRAINT timetables_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

CREATE UNIQUE INDEX demo_professors_email_idx ON public.demo_professors (email);
CREATE INDEX demo_students_context_idx ON public.demo_students (program_code, semester_number, group_code);
CREATE INDEX timetable_changes_session_idx ON public.timetable_session_changes (timetable_session_id, affected_date);
CREATE INDEX timetable_notification_reads_notice_idx ON public.timetable_notification_reads (notification_id);
CREATE INDEX timetable_notifications_created_idx ON public.timetable_notifications (created_at DESC);
CREATE INDEX timetable_sessions_by_timetable ON public.timetable_sessions (timetable_id, weekday, starts_at);
CREATE INDEX weekly_occurrence_idx ON public.timetable_session_changes (timetable_session_id, original_date, created_at DESC, id DESC) WHERE ((scope = 'weekly') AND (status = 'approved'));

ALTER TABLE public.demo_professors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.demo_students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.module_teaching_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.program_semesters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.programs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.semester_modules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.timetable_notification_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.timetable_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.timetable_session_changes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.timetable_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.timetables ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE
  public.timetable_session_changes,
  public.timetable_sessions,
  public.demo_professors,
  public.demo_students,
  public.module_teaching_assignments,
  public.program_semesters,
  public.programs,
  public.rooms,
  public.semester_modules,
  public.timetable_notification_reads,
  public.timetable_notifications,
  public.timetables
FROM anon, authenticated;
REVOKE ALL ON public.timetable_notification_reads FROM PUBLIC;

insert into public.rooms (code, kind)
values
  ('AMPHI-4', 'amphitheater'),
  ('AMPHI-5', 'amphitheater')
on conflict (code) do nothing;
