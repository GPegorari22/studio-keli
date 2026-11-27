-- Atualiza o cadastro da professora para receber os mesmos metadados da avaliacao.
drop function if exists public.professora_salvar_evolucao(integer, integer, jsonb, text);
drop function if exists public.professora_salvar_evolucao(integer, integer, jsonb, date, text, text);

create or replace function public.professora_salvar_evolucao(
  p_id_aluno integer,
  p_id_turma integer,
  p_avaliacao jsonb,
  p_data_avaliacao date default current_date,
  p_metas text default 'ROYAL BALLET',
  p_observacao text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  prof public.professor;
  avaliacao_nova public.avaliacao;
  item record;
  criterio public.criterio_avaliacao;
begin
  select * into prof from public.professora_atual();

  if prof.id_professor is null or not exists (
    select 1
    from public.matricula as matricula
    join public.turma as turma on turma.id_turma = matricula.id_turma
    where matricula.id_aluno = p_id_aluno
      and turma.id_turma = p_id_turma
      and turma.id_professor = prof.id_professor
  ) then
    raise exception 'Aluno nao pertence a uma turma da professora.' using errcode = '42501';
  end if;

  insert into public.avaliacao (id_aluno, id_professor, data_avaliacao, metas, observacoes)
  values (
    p_id_aluno,
    prof.id_professor,
    coalesce(p_data_avaliacao, current_date),
    nullif(trim(coalesce(p_metas, 'ROYAL BALLET')), ''),
    nullif(trim(p_observacao), '')
  )
  returning * into avaliacao_nova;

  for item in
    select itens.nome, itens.valor
    from jsonb_each_text(coalesce(p_avaliacao, '{}'::jsonb)) as itens(nome, valor)
    where itens.valor ~ '^[0-9]+([.][0-9]+)?$'
  loop
    select * into criterio
    from public.criterio_avaliacao as criterio_registro
    where lower(trim(criterio_registro.nome)) = lower(trim(item.nome))
    order by criterio_registro.id_criterio
    limit 1;

    if criterio.id_criterio is null then
      insert into public.criterio_avaliacao (nome, descricao)
      values (item.nome, 'Criterio de evolucao do aluno.')
      returning * into criterio;
    end if;

    insert into public.avaliacao_criterio (id_avaliacao, id_criterio, nota, observacao)
    values (avaliacao_nova.id_avaliacao, criterio.id_criterio, item.valor::numeric, null);
  end loop;

  return jsonb_build_object('id', avaliacao_nova.id_avaliacao);
end;
$$;

revoke all on function public.professora_salvar_evolucao(integer, integer, jsonb, date, text, text) from public, anon;
grant execute on function public.professora_salvar_evolucao(integer, integer, jsonb, date, text, text) to authenticated;
