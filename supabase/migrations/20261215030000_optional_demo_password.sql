-- New fixtures use Supabase Auth exclusively. Preserve existing accounts.
alter table public.demo_students alter column demo_password drop not null;
