-- Diffusion des annonces, lectures et mises à jour en temps réel.

CREATE FUNCTION public.create_timetable_change_notification() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare source_session public.timetable_sessions;
begin
  select * into source_session
  from public.timetable_sessions
  where id = new.timetable_session_id;

  insert into public.timetable_notifications(
    timetable_session_id, change_id, scope, audience, title, message
  ) values (
    new.timetable_session_id,
    new.id,
    new.scope,
    case when new.scope = 'permanent' then 'admin' else 'students' end,
    case when new.cancelled then 'Séance annulée'
         when new.scope = 'weekly' then 'Changement cette semaine'
         else 'Demande de changement à valider' end,
    public.describe_timetable_change(new, source_session)
  );
  return new;
end;
$$;
REVOKE ALL ON FUNCTION public.create_timetable_change_notification() FROM PUBLIC;

CREATE FUNCTION public.mark_timetable_notifications_read(p_ids uuid[]) RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  insert into public.timetable_notification_reads(notification_id)
  select n.id from public.timetable_notifications n
  where n.id=any(p_ids) and n.audience in ('students','all')
  on conflict do nothing;
$$;
REVOKE ALL ON FUNCTION public.mark_timetable_notifications_read(p_ids uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.mark_timetable_notifications_read(p_ids uuid[]) TO authenticated;

CREATE TRIGGER timetable_change_notification AFTER INSERT ON public.timetable_session_changes FOR EACH ROW EXECUTE FUNCTION public.create_timetable_change_notification();

ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.timetable_notification_reads;
ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.timetable_notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.timetable_session_changes;
ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.timetable_sessions;
