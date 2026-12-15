create or replace function public.describe_timetable_change(
  p_change public.timetable_session_changes,
  p_source public.timetable_sessions
)
returns text language plpgsql immutable set search_path = public as $$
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
