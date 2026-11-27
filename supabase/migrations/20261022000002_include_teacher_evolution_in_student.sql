-- Faz as avaliações registradas pela professora aparecerem na evolução do aluno.
create or replace function public.historico_evolucao_aluno()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  aluno_atual public.aluno%rowtype;
begin
  select aluno.* into aluno_atual
  from public.aluno as aluno
  where aluno.id_usuario = auth.uid()
  limit 1;

  if aluno_atual.id_aluno is null then
    return jsonb_build_object('erro', 'Não encontramos um perfil de aluno para este e-mail.');
  end if;

  return coalesce((
    select jsonb_agg(historico.registro order by historico.data_sort)
    from (
      select jsonb_build_object(
        'data', avaliacao.data_avaliacao,
        'nota', round(case when avg(avaliacao_criterio.nota) <= 10 then avg(avaliacao_criterio.nota) * 10 else avg(avaliacao_criterio.nota) end)
      ) as registro, avaliacao.data_avaliacao::date as data_sort
      from public.avaliacao as avaliacao
      left join public.avaliacao_criterio as avaliacao_criterio on avaliacao_criterio.id_avaliacao = avaliacao.id_avaliacao
      where avaliacao.id_aluno = aluno_atual.id_aluno
      group by avaliacao.id_avaliacao, avaliacao.data_avaliacao

      union all

      select jsonb_build_object(
        'data', evolucao.criado_em::date,
        'nota', round(avg(item.valor::numeric) * 20)
      ) as registro, evolucao.criado_em::date as data_sort
      from public.professora_evolucao as evolucao
      cross join lateral jsonb_each_text(evolucao.avaliacao) as item(nome, valor)
      where evolucao.id_aluno = aluno_atual.id_aluno
        and item.valor ~ '^[0-9]+([.][0-9]+)?$'
      group by evolucao.id_evolucao, evolucao.criado_em
      order by data_sort
      limit 12
    ) as historico
  ), '[]'::jsonb);
end;
$$;

grant execute on function public.historico_evolucao_aluno() to authenticated;

create or replace function public.detalhes_evolucao_aluno()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  aluno_atual public.aluno%rowtype;
  ultima_professora public.professora_evolucao%rowtype;
begin
  select aluno.* into aluno_atual
  from public.aluno as aluno
  where aluno.id_usuario = auth.uid()
  limit 1;

  if aluno_atual.id_aluno is null then
    return jsonb_build_object('erro', 'Não encontramos um perfil de aluno para este e-mail.');
  end if;

  select evolucao.* into ultima_professora
  from public.professora_evolucao as evolucao
  where evolucao.id_aluno = aluno_atual.id_aluno
  order by evolucao.criado_em desc, evolucao.id_evolucao desc
  limit 1;

  if ultima_professora.id_evolucao is not null then
    return jsonb_build_object(
      'avaliacao', jsonb_build_object(
        'data', ultima_professora.criado_em::date,
        'metas', 'ROYAL BALLET',
        'observacoes', ultima_professora.observacao
      ),
      'criterios', coalesce((
        select jsonb_agg(
          jsonb_build_object('nome', item.nome, 'nota', item.valor::numeric * 20, 'observacao', null)
          order by item.nome
        )
        from jsonb_each_text(ultima_professora.avaliacao) as item(nome, valor)
        where item.valor ~ '^[0-9]+([.][0-9]+)?$'
      ), '[]'::jsonb)
    );
  end if;

  return jsonb_build_object(
    'avaliacao', (
      select jsonb_build_object(
        'data', avaliacao.data_avaliacao,
        'metas', avaliacao.metas,
        'observacoes', avaliacao.observacoes
      )
      from public.avaliacao as avaliacao
      where avaliacao.id_aluno = aluno_atual.id_aluno
      order by avaliacao.data_avaliacao desc, avaliacao.id_avaliacao desc
      limit 1
    ),
    'criterios', coalesce((
      select jsonb_agg(
        jsonb_build_object('nome', criterio.nome, 'nota', avaliacao_criterio.nota, 'observacao', avaliacao_criterio.observacao)
        order by criterio.nome
      )
      from public.avaliacao_criterio as avaliacao_criterio
      join public.criterio_avaliacao as criterio on criterio.id_criterio = avaliacao_criterio.id_criterio
      where avaliacao_criterio.id_avaliacao = (
        select avaliacao.id_avaliacao
        from public.avaliacao as avaliacao
        where avaliacao.id_aluno = aluno_atual.id_aluno
        order by avaliacao.data_avaliacao desc, avaliacao.id_avaliacao desc
        limit 1
      )
    ), '[]'::jsonb)
  );
end;
$$;

grant execute on function public.detalhes_evolucao_aluno() to authenticated;
