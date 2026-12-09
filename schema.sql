
-- Kariokê: estrutura do banco no Supabase
-- Cole este arquivo no SQL Editor do Supabase e clique em "Run".

create extension if not exists pgcrypto;

-- Donos: quem pode ver e alterar os pedidos (você)
create table if not exists donos (
  user_id uuid primary key references auth.users(id) on delete cascade
);

-- Pedidos de locação (um por evento)
create table if not exists pedidos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  cliente_nome text not null,
  cliente_cpf text not null,
  cliente_tel text not null,
  cliente_endereco text,
  equipamento text not null check (equipamento in ('k1','k2')),
  data_evento date not null,
  hora_inicio time not null,
  valor_total numeric(10,2) not null default 400,
  valor_entrada numeric(10,2) not null default 200,
  forma_pagamento text not null
    check (forma_pagamento in ('PIX','Cartão de crédito','Cartão de débito')),
  status text not null default 'aguardando_entrada'
    check (status in ('aguardando_entrada','entrada_paga','concluido','ocorrencia','cancelado')),
  entrada_paga_em timestamptz,
  valor_ocorrencia numeric(10,2) not null default 0,
  descricao_ocorrencia text,
  gateway_cobranca_id text,
  pix_copia_cola text,
  termo_aceito_em timestamptz not null
);

-- Avisos recebidos do gateway de pagamento (ajuda a testar e investigar problemas)
create table if not exists avisos_pagamento (
  id bigint generated always as identity primary key,
  recebido_em timestamptz not null default now(),
  payload jsonb not null
);

-- Segurança: ativa a proteção de linhas nas tabelas
alter table donos enable row level security;
alter table pedidos enable row level security;
alter table avisos_pagamento enable row level security;

-- Cliente (com ou sem login): só pode criar pedido novo, aguardando entrada
create policy "cliente cria pedido" on pedidos
  for insert to anon, authenticated
  with check (status = 'aguardando_entrada' and entrada_paga_em is null);

-- Dono: vê todos os pedidos
create policy "dono vê pedidos" on pedidos
  for select to authenticated
  using (exists (select 1 from donos d where d.user_id = auth.uid()));

-- Dono: pode alterar pedidos
create policy "dono altera pedidos" on pedidos
  for update to authenticated
  using (exists (select 1 from donos d where d.user_id = auth.uid()))
  with check (exists (select 1 from donos d where d.user_id = auth.uid()));

-- Dono: vê apenas o próprio registro na lista de donos
create policy "dono vê a si mesmo" on donos
  for select to authenticated
  using (user_id = auth.uid());

-- Depois de criar seu usuário em Authentication > Users, rode este comando
-- trocando o texto pelo UUID do seu usuário:
-- insert into donos (user_id) values ('COLE-AQUI-O-UUID-DO-SEU-USUARIO');
