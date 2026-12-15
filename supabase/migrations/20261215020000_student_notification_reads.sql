-- One receipt per user and announcement. Republishing a timetable removes
-- the corresponding receipts through the existing notification cascade.
create table public.timetable_notification_reads (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  notification_id uuid not null references public.timetable_notifications(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (user_id, notification_id)
);
create index timetable_notification_reads_notice_idx
  on public.timetable_notification_reads(notification_id);
alter table public.timetable_notification_reads enable row level security;
revoke all on public.timetable_notification_reads from public, anon, authenticated;
grant select, insert(notification_id) on public.timetable_notification_reads to authenticated;
create policy read_own_receipts on public.timetable_notification_reads
  for select to authenticated using (user_id=(select auth.uid()));
create policy acknowledge_visible_notifications on public.timetable_notification_reads
  for insert to authenticated with check (
    user_id=(select auth.uid()) and exists (
      select 1 from public.timetable_notifications n
      where n.id=notification_id and n.audience in ('students','all')
    )
  );

-- Ignore notifications removed while this device was offline.
create function public.mark_timetable_notifications_read(p_ids uuid[])
returns void language sql security invoker set search_path='' as $$
  insert into public.timetable_notification_reads(notification_id)
  select n.id from public.timetable_notifications n
  where n.id=any(p_ids) and n.audience in ('students','all')
  on conflict do nothing;
$$;
revoke all on function public.mark_timetable_notifications_read(uuid[]) from public;
grant execute on function public.mark_timetable_notifications_read(uuid[]) to authenticated;
alter publication supabase_realtime add table public.timetable_notification_reads;
