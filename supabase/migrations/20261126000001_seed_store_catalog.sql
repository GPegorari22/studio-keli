-- Catálogo inicial da loja do Studio Keli.
-- A migration é idempotente: pode ser aplicada novamente sem duplicar produtos.
do $$
declare
  categoria_calcados integer;
  categoria_vestuario integer;
  categoria_acessorios integer;
  categoria_outros integer;
begin
  insert into public.categoria_produto (nome, descricao)
  select 'Calçados', 'Sapatilhas e calçados para dança.'
  where not exists (
    select 1 from public.categoria_produto where lower(trim(nome)) = lower('Calçados')
  );

  insert into public.categoria_produto (nome, descricao)
  select 'Vestuário', 'Roupas e peças para aulas e ensaios.'
  where not exists (
    select 1 from public.categoria_produto where lower(trim(nome)) = lower('Vestuário')
  );

  insert into public.categoria_produto (nome, descricao)
  select 'Acessórios', 'Acessórios para a rotina de dança.'
  where not exists (
    select 1 from public.categoria_produto where lower(trim(nome)) = lower('Acessórios')
  );

  insert into public.categoria_produto (nome, descricao)
  select 'Outros', 'Outros produtos do Studio.'
  where not exists (
    select 1 from public.categoria_produto where lower(trim(nome)) = lower('Outros')
  );

  select id_categoria into categoria_calcados
  from public.categoria_produto
  where lower(trim(nome)) = lower('Calçados')
  order by id_categoria limit 1;

  select id_categoria into categoria_vestuario
  from public.categoria_produto
  where lower(trim(nome)) = lower('Vestuário')
  order by id_categoria limit 1;

  select id_categoria into categoria_acessorios
  from public.categoria_produto
  where lower(trim(nome)) = lower('Acessórios')
  order by id_categoria limit 1;

  select id_categoria into categoria_outros
  from public.categoria_produto
  where lower(trim(nome)) = lower('Outros')
  order by id_categoria limit 1;

  insert into public.produto
    (nome, descricao, preco, estoque, estoque_minimo, sku, id_categoria, tamanhos_disponiveis)
  select 'Sapatilha de lona rosa', 'Sapatilha leve para aulas de ballet.', 89.90, 24, 5,
    'KELI-CAL-001', categoria_calcados, array['24', '25', '26', '27', '28', '29', '30']::text[]
  where not exists (select 1 from public.produto where sku = 'KELI-CAL-001');

  -- Fotos externas de catálogo. O fallback local continua sendo usado caso alguma
  -- origem fique indisponível.
  insert into public.imagem_produto (id_produto, caminho, principal, ordem)
  select produto.id_produto, fotos.caminho, true, 1
  from (values
    ('KELI-CAL-001', 'https://images.pexels.com/photos/5051137/pexels-photo-5051137.jpeg?auto=compress&cs=tinysrgb&w=900')
  ) as fotos(sku, caminho)
  join public.produto as produto on produto.sku = fotos.sku
  where not exists (
    select 1 from public.imagem_produto as imagem
    where imagem.id_produto = produto.id_produto and imagem.principal = true
  );
end;
$$;
