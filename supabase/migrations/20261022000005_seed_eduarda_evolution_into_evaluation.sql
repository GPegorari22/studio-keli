-- Migra a evolução já registrada da Eduarda para o fluxo acadêmico principal.
do $$
declare
  evolucao_registro record;
  avaliacao_nova public.avaliacao;
  item record;
  criterio public.criterio_avaliacao;
begin
  for evolucao_registro in
    select registro.*
    from public.professora_evolucao as registro
    join public.aluno as aluno on aluno.id_aluno = registro.id_aluno
    where lower(trim(aluno.nome)) like 'eduarda%'
    order by registro.criado_em, registro.id_evolucao
  loop
    if not exists (
      select 1
      from public.avaliacao as avaliacao
      where avaliacao.id_aluno = evolucao_registro.id_aluno
        and avaliacao.id_professor = evolucao_registro.id_professor
        and avaliacao.data_avaliacao = evolucao_registro.criado_em::date
        and avaliacao.metas = 'ROYAL BALLET'
        and coalesce(avaliacao.observacoes, '') = coalesce(evolucao_registro.observacao, '')
    ) then
      insert into public.avaliacao (id_aluno, id_professor, data_avaliacao, metas, observacoes)
      values (
        evolucao_registro.id_aluno,
        evolucao_registro.id_professor,
        evolucao_registro.criado_em::date,
        'ROYAL BALLET',
        nullif(trim(evolucao_registro.observacao), '')
      )
      returning * into avaliacao_nova;

      for item in
        select itens.nome, itens.valor
        from jsonb_each_text(coalesce(evolucao_registro.avaliacao, '{}'::jsonb)) as itens(nome, valor)
        where itens.valor ~ '^[0-9]+([.][0-9]+)?$'
      loop
        select * into criterio
        from public.criterio_avaliacao as criterio_registro
        where lower(trim(criterio_registro.nome)) = lower(trim(item.nome))
        order by id_criterio
        limit 1;

        if criterio.id_criterio is null then
          insert into public.criterio_avaliacao (nome, descricao)
          values (item.nome, 'Critério de evolução do aluno.')
          returning * into criterio;
        end if;

        insert into public.avaliacao_criterio (id_avaliacao, id_criterio, nota, observacao)
        values (avaliacao_nova.id_avaliacao, criterio.id_criterio, item.valor::numeric, null);
      end loop;
    end if;
  end loop;
end;
$$;
