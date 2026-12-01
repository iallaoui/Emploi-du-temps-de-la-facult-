create table public.demo_professors (
  code text primary key,
  name text not null
);

alter table public.demo_professors enable row level security;
revoke all privileges on public.demo_professors from anon, authenticated;
grant select on public.demo_professors to authenticated;

create policy "Authenticated users read demo professors" on public.demo_professors
  for select to authenticated using (true);
