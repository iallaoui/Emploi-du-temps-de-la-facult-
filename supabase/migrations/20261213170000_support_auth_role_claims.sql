create or replace function public.has_app_role(p_role text)
returns boolean language sql stable set search_path = '' as $$
  select
    (auth.jwt() -> 'app_metadata' ->> 'role') = p_role
    or (p_role = 'generator' and (auth.jwt() ->> 'email') = 'admin@faculte.demo')
    or (p_role = 'professor' and (auth.jwt() ->> 'email') like 'enseignant%@faculte.demo')
    or (p_role = 'student' and (auth.jwt() ->> 'email') like '%@etudiant.faculte.demo');
$$;
