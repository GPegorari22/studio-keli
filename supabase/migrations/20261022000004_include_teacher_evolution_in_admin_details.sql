-- Inclui no perfil administrativo as avaliações registradas pela professora.
create or replace function public.detalhes_aluno_admin(p_id_aluno integer)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Acesso administrativo não autorizado.' using errcode = '42501';
  end if;

  return jsonb_build_object(
    'evolucao', coalesce((
      select jsonb_agg(historico.registro order by historico.data_sort)
      from (
        select jsonb_build_object(
          'data', avaliacao.data_avaliacao,
          'nota', round(case when avg(avaliacao_criterio.nota) <= 10 then avg(avaliacao_criterio.nota) * 10 else avg(avaliacao_criterio.nota) end)
        ) as registro, avaliacao.data_avaliacao::date as data_sort
        from public.avaliacao as avaliacao
        left join public.avaliacao_criterio as avaliacao_criterio on avaliacao_criterio.id_avaliacao = avaliacao.id_avaliacao
        where avaliacao.id_aluno = p_id_aluno
        group by avaliacao.id_avaliacao, avaliacao.data_avaliacao

        union all

        select jsonb_build_object(
          'data', evolucao.criado_em::date,
          'nota', round(avg(item.valor::numeric) * 20)
        ) as registro, evolucao.criado_em::date as data_sort
        from public.professora_evolucao as evolucao
        cross join lateral jsonb_each_text(evolucao.avaliacao) as item(nome, valor)
        where evolucao.id_aluno = p_id_aluno
          and item.valor ~ '^[0-9]+([.][0-9]+)?$'
        group by evolucao.id_evolucao, evolucao.criado_em
      ) as historico
    ), '[]'::jsonb),
    'financeiro', jsonb_build_object(
      'proximo_vencimento', (
        select jsonb_build_object('competencia', mensalidade.competencia, 'vencimento', mensalidade.vencimento, 'valor', mensalidade.valor, 'status', mensalidade.status)
        from public.mensalidade as mensalidade
        where mensalidade.id_aluno = p_id_aluno and lower(trim(mensalidade.status)) not in ('pago', 'quitado', 'quitada')
        order by mensalidade.vencimento
        limit 1
      ),
      'total_pago_ano', coalesce((
        select sum(pagamento.valor)
        from public.pagamento as pagamento
        join public.mensalidade as mensalidade on mensalidade.id_mensalidade = pagamento.id_mensalidade
        where mensalidade.id_aluno = p_id_aluno and extract(year from pagamento.data_pagamento) = extract(year from current_date)
      ), 0),
      'mensalidades', coalesce((
        select jsonb_agg(jsonb_build_object('competencia', mensalidade.competencia, 'vencimento', mensalidade.vencimento, 'valor', mensalidade.valor, 'status', mensalidade.status) order by mensalidade.vencimento desc)
        from public.mensalidade as mensalidade
        where mensalidade.id_aluno = p_id_aluno
      ), '[]'::jsonb)
    )
  );
end;
$$;

revoke all on function public.detalhes_aluno_admin(integer) from public;
grant execute on function public.detalhes_aluno_admin(integer) to authenticated;
