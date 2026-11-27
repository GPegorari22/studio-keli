-- Permite excluir produtos sem apagar o histórico de pedidos.
-- O nome do produto é mantido no item do pedido antes de a FK ser anulada.
alter table public.itens_pedido
  add column if not exists nome_produto_snapshot text;

update public.itens_pedido as item
set nome_produto_snapshot = produto.nome
from public.produto as produto
where produto.id_produto = item.id_produto
  and nullif(trim(item.nome_produto_snapshot), '') is null;

alter table public.itens_pedido
  alter column id_produto drop not null;

alter table public.itens_pedido
  drop constraint if exists itens_pedido_id_produto_fkey;

alter table public.itens_pedido
  add constraint itens_pedido_id_produto_fkey
  foreign key (id_produto)
  references public.produto(id_produto)
  on delete set null;
