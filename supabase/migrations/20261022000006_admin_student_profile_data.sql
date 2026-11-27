-- Retorna os dados completos do aluno usados no modal administrativo.
create or replace function public.dados_aluno_admin(p_id_aluno integer)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  perfil public.aluno;
begin
  if not public.is_admin() then
    raise exception 'Acesso administrativo não autorizado.' using errcode = '42501';
  end if;

  select aluno.* into perfil
  from public.aluno as aluno
  where aluno.id_aluno = p_id_aluno
  limit 1;

  if perfil.id_aluno is null then
    raise exception 'Aluno não encontrado.';
  end if;

  return jsonb_build_object(
    'id', perfil.id_aluno,
    'nome', perfil.nome,
    'email', perfil.email,
    'telefone', perfil.telefone,
    'cpf', perfil.cpf,
    'data_nascimento', perfil.data_nascimento,
    'foto_perfil', perfil.foto_perfil,
    'status', perfil.status
  );
end;
$$;

revoke all on function public.dados_aluno_admin(integer) from public, anon;
grant execute on function public.dados_aluno_admin(integer) to authenticated;
