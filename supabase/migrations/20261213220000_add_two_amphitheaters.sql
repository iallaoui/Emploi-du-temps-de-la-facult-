insert into public.rooms (code, kind)
values
  ('AMPHI-4', 'amphitheater'),
  ('AMPHI-5', 'amphitheater')
on conflict (code) do nothing;
