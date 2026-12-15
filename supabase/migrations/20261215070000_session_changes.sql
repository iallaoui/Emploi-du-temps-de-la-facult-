-- Disponibilités, annulations et validation des demandes.

CREATE FUNCTION public.get_change_availability(p_session uuid, p_weekday smallint, p_kind text) RETURNS TABLE(room_code text, starts_at time without time zone, ends_at time without time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare source_session public.timetable_sessions;
begin
  select s.* into source_session
  from public.timetable_sessions s
  where s.id = p_session
    and public.can_modify_timetable_session(s.id);
  if not found then raise exception 'Séance non autorisée.'; end if;

  return query
  with hours(start_at, end_at) as (
    values ('08:00:00'::time, '10:00:00'::time),
           ('10:00:00'::time, '12:00:00'::time),
           ('14:00:00'::time, '16:00:00'::time),
           ('16:00:00'::time, '18:00:00'::time)
  ), compatible_rooms as (
    select r.code from public.rooms r
    where (p_kind = 'lecture' and r.kind = 'amphitheater')
       or (p_kind = 'tutorial' and r.kind = 'tutorialRoom')
       or (p_kind = 'practical' and r.kind = 'lab')
  )
  select cr.code, h.start_at, h.end_at
  from compatible_rooms cr cross join hours h
  where not exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = p_weekday
      and other.room_code = cr.code
      and other.starts_at < h.end_at and other.ends_at > h.start_at
  )
  and not exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = p_weekday
      and other.professor_code = source_session.professor_code
      and other.starts_at < h.end_at and other.ends_at > h.start_at
  )
  and (source_session.group_code is null or not exists (
    select 1 from public.timetable_sessions other
    where other.timetable_id = source_session.timetable_id
      and other.id <> source_session.id
      and other.status = 'scheduled'
      and other.weekday = p_weekday
      and other.group_code = source_session.group_code
      and other.starts_at < h.end_at and other.ends_at > h.start_at
  ))
  order by h.start_at, cr.code;
end;
$$;
REVOKE ALL ON FUNCTION public.get_change_availability(p_session uuid, p_weekday smallint, p_kind text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_change_availability(p_session uuid, p_weekday smallint, p_kind text) TO authenticated;

CREATE FUNCTION public.available_change_slots(p_session uuid, p_weekday smallint, p_original date) RETURNS TABLE(room_code text, starts_at time without time zone, ends_at time without time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  src public.timetable_sessions;
  target_day date;
begin
  select s.* into src from public.timetable_sessions s
  where s.id=p_session and s.status='scheduled' and public.can_modify_timetable_session(s.id);
  if not found then raise exception 'Séance non autorisée.'; end if;
  if p_weekday not between 1 and 5 then return; end if;
  target_day := p_original - src.weekday::int + p_weekday::int;
  if p_original is not null and (
    extract(isodow from p_original) <> src.weekday or
    exists (select from (values (p_original),(target_day)) d(dt)
      where not ((src.semester_number%2=1 and extract(month from dt) between 9 and 12)
          or (src.semester_number%2=0 and extract(month from dt) between 2 and 6)))
  ) then return; end if;

  return query
  with others as (
    select s.* from public.timetable_sessions s
    where s.timetable_id=src.timetable_id and s.status='scheduled' and s.id<>src.id
  ), latest as (
    select distinct on (c.timetable_session_id,c.original_date) c.*
    from public.timetable_session_changes c join others o on o.id=c.timetable_session_id
    where c.scope='weekly' and c.status='approved'
    order by c.timetable_session_id,c.original_date,c.created_at desc,c.id desc
  ), busy as (
    select o.id,o.room_code as room,o.starts_at as t1,o.ends_at as t2
    from others o where o.weekday=p_weekday and not exists (
      select from latest l where l.timetable_session_id=o.id and l.original_date=target_day
    )
    union all
    select o.id,coalesce(l.room_code,o.room_code),coalesce(l.starts_at,o.starts_at),
      coalesce(l.ends_at,o.ends_at)
    from latest l join others o on o.id=l.timetable_session_id
    where not l.cancelled and (l.affected_date=target_day or
      (p_original is null and l.affected_date>=current_date and extract(isodow from l.affected_date)=p_weekday))
  )
  select r.code::text,h.t,h.t+interval '2 hours'
  from public.rooms r cross join (values (time '08:00'),(time '10:00'),(time '14:00'),(time '16:00')) h(t)
  where r.kind::text=case src.kind when 'lecture' then 'amphitheater'
    when 'tutorial' then 'tutorialRoom' when 'practical' then 'lab' end
  and not (src.weekday=p_weekday and src.room_code=r.code and src.starts_at=h.t)
  and not exists (
    select from busy b join others o on o.id=b.id
    where b.t1<h.t+interval '2 hours' and b.t2>h.t and
      (b.room=r.code or o.professor_code=src.professor_code or
       (o.semester_number=src.semester_number and o.program_codes && src.program_codes
        and (o.kind='lecture' or src.kind='lecture' or o.group_code=src.group_code)))
  ) order by h.t,r.code;
end;
$$;
REVOKE ALL ON FUNCTION public.available_change_slots(p_session uuid, p_weekday smallint, p_original date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.available_change_slots(p_session uuid, p_weekday smallint, p_original date) TO authenticated;

CREATE FUNCTION public.mark_temporary_change_approved() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.scope = 'weekly' then
    new.status := 'approved';
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.validate_timetable_change() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  src public.timetable_sessions;
begin
  select * into strict src from public.timetable_sessions where id=new.timetable_session_id;
  perform 1 from public.timetables where id=src.timetable_id for update;
  select * into strict src from public.timetable_sessions where id=new.timetable_session_id;
  new.weekday := coalesce(new.weekday,extract(isodow from new.affected_date)::smallint,src.weekday);
  if new.scope='weekly' then
    new.original_date := coalesce(new.original_date,new.affected_date -
      ((extract(isodow from new.affected_date)::int-src.weekday+7)%7));
    if extract(isodow from new.original_date)<>src.weekday or
       new.affected_date<>new.original_date-src.weekday::int+new.weekday::int then
      raise exception 'Les dates ne correspondent pas à la semaine choisie.';
    end if;
  end if;
  if not new.cancelled and not exists (
    select from public.available_change_slots(src.id,new.weekday::smallint,new.original_date) a
    where a.room_code=coalesce(new.room_code,src.room_code)
      and a.starts_at=coalesce(new.starts_at,src.starts_at)
      and a.ends_at=coalesce(new.ends_at,src.ends_at)
  ) then raise exception 'Ce créneau est indisponible. Choisissez une autre salle ou un autre horaire.';
  end if;
  return new;
end;
$$;
REVOKE ALL ON FUNCTION public.validate_timetable_change() FROM PUBLIC;

CREATE FUNCTION public.describe_timetable_change(p_change public.timetable_session_changes, p_source public.timetable_sessions) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'public'
    AS $$
declare
  details text[] := array[]::text[];
  source_day text;
  target_day text;
begin
  source_day := (array['lundi','mardi','mercredi','jeudi','vendredi','samedi'])[p_source.weekday];
  target_day := (array['lundi','mardi','mercredi','jeudi','vendredi','samedi'])[coalesce(p_change.weekday, p_source.weekday)];

  if p_change.cancelled then
    return format(
      'Annulation %s — %s · la séance du %s%s à %s en salle %s est annulée.',
      case when p_change.scope = 'weekly' then 'temporaire' else 'définitive' end,
      p_source.module_code,
      target_day,
      case when p_change.affected_date is null then '' else ' (' || to_char(p_change.affected_date, 'DD/MM/YYYY') || ')' end,
      to_char(p_source.starts_at, 'HH24:MI'),
      coalesce(p_source.room_code, 'non précisée')
    );
  end if;

  if p_change.weekday is not null and p_change.weekday <> p_source.weekday then
    details := array_append(details, format('Jour : %s → %s', source_day, target_day));
  end if;
  if p_change.starts_at is not null and
     (p_change.starts_at <> p_source.starts_at or p_change.ends_at <> p_source.ends_at) then
    details := array_append(details, format(
      'Horaire : %s–%s → %s–%s',
      to_char(p_source.starts_at, 'HH24:MI'), to_char(p_source.ends_at, 'HH24:MI'),
      to_char(p_change.starts_at, 'HH24:MI'), to_char(p_change.ends_at, 'HH24:MI')
    ));
  end if;
  if p_change.room_code is not null and p_change.room_code <> p_source.room_code then
    details := array_append(details, format('Salle : %s → %s', coalesce(p_source.room_code, 'non précisée'), p_change.room_code));
  end if;
  if cardinality(details) = 0 then return 'Aucun changement détecté.'; end if;
  return format(
    'Changement %s — %s · %s%s',
    case when p_change.scope = 'weekly' then 'temporaire' else 'définitif' end,
    p_source.module_code,
    array_to_string(details, ' · '),
    case when p_change.affected_date is null then '' else ' · Valable le : ' || to_char(p_change.affected_date, 'DD/MM/YYYY') end
  );
end;
$$;

CREATE FUNCTION public.review_timetable_change(p_change_id uuid, p_approve boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  requested public.timetable_session_changes;
begin
  if not (public.has_app_role('generator')
      or (auth.jwt() ->> 'email') = 'admin@faculte.demo') then
    raise exception 'Seul le gestionnaire peut valider une demande.';
  end if;

  select * into requested
  from public.timetable_session_changes
  where id = p_change_id
  for update;
  if not found then raise exception 'Demande introuvable.'; end if;
  if requested.status <> 'pending' then
    raise exception 'Demande déjà traitée: %.', requested.status;
  end if;

  update public.timetable_session_changes
  set status = case when p_approve then 'approved' else 'rejected' end,
      reviewed_by = auth.uid(), reviewed_at = statement_timestamp()
  where id = p_change_id;

  if p_approve then
    update public.timetable_sessions
    set weekday = coalesce(requested.weekday, weekday),
        room_code = coalesce(requested.room_code, room_code),
        starts_at = coalesce(requested.starts_at, starts_at),
        ends_at = coalesce(requested.ends_at, ends_at),
        status = case when requested.cancelled then 'cancelled' else status end
    where id = requested.timetable_session_id;

    update public.timetable_notifications
    set audience = 'students',
        title = case when requested.cancelled then 'Séance annulée'
                     else 'Emploi du temps modifié' end,
        message = case when requested.cancelled then 'La séance a été annulée.'
                       else 'Le changement a été confirmé par l’administration.' end
    where change_id = requested.id;
  end if;
end;
$$;
REVOKE ALL ON FUNCTION public.review_timetable_change(p_change_id uuid, p_approve boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_timetable_change(p_change_id uuid, p_approve boolean) TO authenticated;

CREATE TRIGGER timetable_change_status BEFORE INSERT ON public.timetable_session_changes FOR EACH ROW EXECUTE FUNCTION public.mark_temporary_change_approved();

CREATE TRIGGER timetable_change_validation BEFORE INSERT ON public.timetable_session_changes FOR EACH ROW EXECUTE FUNCTION public.validate_timetable_change();

CREATE TRIGGER recheck_permanent_slot BEFORE UPDATE OF status ON public.timetable_session_changes FOR EACH ROW WHEN (((old.status = 'pending'::text) AND (new.status = 'approved'::text) AND (new.scope = 'permanent'::text))) EXECUTE FUNCTION public.validate_timetable_change();
