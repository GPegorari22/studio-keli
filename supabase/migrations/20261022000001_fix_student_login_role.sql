-- Evita que contas com perfil "funcionario" sejam tratadas como professoras.
create or replace function public.professora_atual()
returns public.professor
language sql stable security definer set search_path = ''
as $$
  select p.*
  from public.professor p
  join public.usuario u on u.id_usuario = p.id_usuario
  join public.perfil pf on pf.id_perfil = u.id_perfil
  where u.id_usuario = auth.uid()
    and lower(trim(coalesce(u.status, 'ativo'))) in ('ativo', 'ativa')
    and lower(trim(pf.nome)) in ('professor', 'professora', 'professores')
  order by p.id_professor
  limit 1;
$$;

revoke all on function public.professora_atual() from public, anon;
grant execute on function public.professora_atual() to authenticated;
