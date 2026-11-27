# Sistema de Gestão para Autônomo(a), Web Design

Cole o bloco "Prompt inicial" direto no Claude Code. O resto do arquivo é a especificação que ele deve seguir durante a construção, pode deixar como `CLAUDE.md` na raiz do projeto pra ele consultar sempre.

---

## Prompt inicial

```
Quero construir um sistema web pra gerenciar minha rotina como freelancer de web design.
Centraliza clientes, projetos, briefing, contratos e pagamentos em um só lugar.

Stack: Next.js (App Router) + Supabase (banco + auth) + Tailwind.
Deploy: Vercel.

Sistema de uso único (só eu uso), sem multi-tenant, sem cadastro público.

Segue a especificação completa abaixo pra estrutura de dados, telas e regras de negócio.
Constrói a Fase 1 primeiro (ver seção "Fases"), completa e funcional, antes de
qualquer coisa da Fase 2.

Antes de começar, gera o schema do Supabase (SQL de criação das tabelas + RLS)
e me mostra pra eu rodar manualmente no painel do Supabase.
```

---

## Contexto

Freelancer de web design e design, atende clientes reais (sites institucionais,
landing pages, e-commerce). Precisa parar de controlar cliente por planilha e
WhatsApp espalhado, quer um lugar só pra ver em que pé está cada projeto, o que
falta cobrar e o que falta assinar.

## Stack técnica

- Next.js 14+ (App Router), TypeScript
- Supabase (Postgres + Auth + Storage se precisar anexar arquivo de briefing)
- Tailwind CSS
- Deploy na Vercel

Motivo da escolha: mesma stack do sistema fitness que já está construindo pro
seu marido. Reaproveita padrão de auth, deploy e o que já aprendeu de Supabase
em vez de estrear stack nova num sistema pra uso próprio.

## Autenticação

Uso único, uma pessoa só. Não precisa de sistema de cadastro nem convite.

- Supabase Auth, login por e-mail/senha (ou magic link)
- Só um usuário permitido: restringe por e-mail direto no código ou cria manualmente
  o usuário no painel do Supabase e desativa signup público
- RLS em todas as tabelas: só libera leitura/escrita pra usuário autenticado
  (`auth.uid() is not null`), já que é o único usuário do sistema

## Modelagem de dados

```sql
create table clientes (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  empresa text,
  nicho text,
  email text,
  whatsapp text,
  origem text, -- indicação, instagram, site, etc.
  status text default 'ativo', -- ativo, inativo
  observacoes text,
  criado_em timestamptz default now()
);

create table projetos (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid references clientes(id) on delete cascade,
  nome text not null,
  tipo text, -- site institucional, landing page, e-commerce, sistema, outro
  status text default 'briefing',
  -- valores possíveis: briefing, orcamento_enviado, aprovado,
  -- em_desenvolvimento, em_revisao, entregue, concluido, cancelado
  valor_total numeric,
  data_inicio date,
  prazo_entrega date,
  link_projeto text, -- staging, repositório, o que fizer sentido
  observacoes text,
  criado_em timestamptz default now()
);

create table briefings (
  id uuid primary key default gen_random_uuid(),
  projeto_id uuid references projetos(id) on delete cascade,
  objetivo text,
  publico_alvo text,
  referencias text, -- links de referência visual
  tem_identidade_visual boolean default false,
  cores_preferidas text,
  conteudo_disponivel boolean default false, -- já tem texto/imagem pronto?
  funcionalidades text, -- blog, loja, formulário, área de membro, etc.
  concorrentes text,
  orcamento_aproximado numeric,
  respostas_extra jsonb, -- perguntas customizadas por tipo de projeto
  criado_em timestamptz default now()
);

create table contratos (
  id uuid primary key default gen_random_uuid(),
  projeto_id uuid references projetos(id) on delete cascade,
  status text default 'rascunho', -- rascunho, enviado, assinado
  link_documento text, -- link do Autentique ou similar
  data_envio date,
  data_assinatura date,
  criado_em timestamptz default now()
);

create table pagamentos (
  id uuid primary key default gen_random_uuid(),
  projeto_id uuid references projetos(id) on delete cascade,
  tipo text, -- entrada, parcela, pagamento_unico, final
  valor numeric not null,
  vencimento date not null,
  status text default 'pendente', -- pendente, pago, atrasado
  forma_pagamento text, -- pix, boleto, cartão, etc.
  data_pagamento date,
  criado_em timestamptz default now()
);
```

Regra pro campo `status` de `pagamentos`: não precisa de cron job. Calcula
"atrasado" em tempo real na query (`vencimento < hoje and data_pagamento is null`)
em vez de guardar um status que pode ficar desatualizado.

## Telas / Funcionalidades

### Dashboard (home)
Cards de resumo, sem gráfico complicado, só números que importam pra decisão do dia:
- Projetos ativos (status entre orçamento_enviado e em_revisao)
- Valor a receber no mês (soma de pagamentos com vencimento no mês, não pagos)
- Pagamentos atrasados (contagem + valor total)
- Contratos aguardando assinatura
- Lista dos próximos 5 vencimentos (projeto, cliente, valor, data)

### Clientes
- Lista com busca por nome/empresa
- Cadastro e edição
- Ao abrir um cliente, mostra todos os projetos dele

### Projetos
- Lista com filtro por status
- Cada projeto abre numa página com abas: Visão geral, Briefing, Contrato, Pagamentos
- Trocar o status do projeto é uma ação direta na página (dropdown ou botões),
  não escondida em formulário de edição

### Briefing
- Formulário estruturado (campos da tabela `briefings`)
- Um briefing por projeto

### Contratos
- Status do contrato + link pro documento externo (Autentique, Google Docs, etc.)
- Marcar como enviado/assinado com data automática do dia

### Pagamentos
- Lista de parcelas do projeto, pode ter mais de uma
- Marcar como pago registra a data automaticamente
- Indicador visual claro pra atrasado (não só uma cor discreta, tem que saltar aos olhos)

## Regras de negócio

- Status do projeto é manual, o sistema não muda sozinho, mas pode sugerir:
  quando contrato vira "assinado", sugere (não força) mudar projeto pra "aprovado"
- Projeto sem cliente não existe, `cliente_id` é obrigatório
- Pagamento sem projeto não existe, `projeto_id` é obrigatório
- Não deixa cadastrar pagamento com vencimento antes da data de início do projeto,
  validação simples de sanidade

## Fora de escopo na v1

Não constrói isso agora, é armadilha clássica de tentar entregar tudo de uma vez:
- Envio automático de cobrança (WhatsApp/e-mail)
- Assinatura de contrato integrada (fica o link externo por enquanto)
- Geração automática de nota fiscal
- Portal do cliente (cliente ver o próprio projeto)
- Multi-usuário

## Fases sugeridas

**Fase 1** (construir primeiro, sistema já útil sozinho):
Clientes, Projetos, Pagamentos, Dashboard. Sem briefing estruturado ainda,
usa campo de observação livre no projeto.

**Fase 2**:
Briefing estruturado, Contratos.

**Fase 3** (só depois de usar o sistema por um tempo e sentir falta):
Integração com InfinitePay pra gerar link de cobrança direto do pagamento
cadastrado, integração com Autentique pra criar o contrato sem sair do sistema.

## Padrões de código

Se quiser manter consistência com o sistema fitness que está construindo pro
seu marido: mesma estrutura de pastas, mesmo padrão de client Supabase
(`lib/supabase/client.ts` e `server.ts`), mesmo padrão de componentes de
formulário. Cola aqui o `CLAUDE.md` daquele projeto se quiser que o Claude Code
siga o mesmo estilo.

---

## Decisões tomadas na construção (2026-09-18)

- Projeto vive em `C:/Users/maahl/Documents/May/gestao` (movido do HD externo em 2026-09-19). Next 16 (App Router, `src/`), Tailwind 4, Supabase via `@supabase/ssr`.
- Schema em `supabase/schema.sql`. `pagamentos` NÃO tem coluna `status`: vem da view `pagamentos_view`
  (`pago` se `data_pagamento`, `atrasado` se `vencimento < hoje`, senão `pendente`).
- Auth: e-mail/senha, único usuário. `ALLOWED_EMAIL` no `.env.local` trava o login; signup público desligado no painel.
- Design System: tokens do guia "May" (Figma Starter File - Mayara) em `src/app/globals.css` como CSS vars + `@theme` do Tailwind.
  Paleta `rosa-*`, `lavanda-*`, `neutro-*`, estados `sucesso/alerta/falha/info`. Radius 4/8/24. Fontes: DM Serif Display
  (títulos, itálico, peso 400) e Plus Jakarta Sans (texto), via `next/font`. Escala de tamanho reduzida pra UI de gestão.
- Componentes de UI em `src/components/ui/` seguem o Botão do guia (primário gradiente rosa-600→400, hover rosa-700, active rosa-900;
  secundário borda rosa-600; terciário link sublinhado) e o Input (borda 2px neutro-100, foco neutro-800).
- Mutations via Server Actions em `src/app/(app)/<modulo>/actions.ts`, validação com zod, `revalidatePath` depois.
- Datas: sempre `date` (string `YYYY-MM-DD`) no banco; formatação pt-BR no `src/lib/format.ts`. Moeda BRL.

## Fase 2 + ajustes (2026-09-19)

- Tipos de projeto NÃO são lista fixa: tabela `tipos_projeto` (nome único, ordem), editável em `/configuracoes`.
  `projetos.tipo` guarda o nome em texto; renomear um tipo propaga pros projetos. Seeds: Landing Page, Página de Vendas,
  E-commerce, Institucional, Página de Links, Blog. Migração pra bancos já criados: `supabase/migrations/002_tipos_projeto.sql`.
- Briefing: aba no projeto, upsert em `briefings` (unique projeto_id). `respostas_extra` (jsonb) sem UI por enquanto.
- Contratos: aba no projeto, vários por projeto, linha do tempo rascunho → enviado → assinado; marcar registra a data do dia.
  Contrato assinado + projeto em briefing/orcamento_enviado mostra banner sugerindo "Aprovado" (não força).
- Server actions específicas de aba ficam em `src/app/(app)/projetos/[id]/<aba>/actions.ts`.

## CRM integrado (escopo adicionado e construído em 2026-09-19, refinar após uso)

O sistema também é o CRM da May: acompanha o lead desde o primeiro contato até virar cliente,
no mesmo lugar dos projetos e pagamentos. Não é um CRM genérico de equipe de vendas: é pra uma
pessoa saber com quem falar hoje e não deixar proposta esfriar.

**Escopo do MVP (aprovado pela May, construído):**

- **Leads** separados de clientes: nome, contato (WhatsApp/e-mail/Instagram), origem, serviço de interesse
  (usa `tipos_projeto`), valor estimado, observações.
- **Funil (pipeline)** com etapas fixas e manuais: `novo` → `em_contato` → `proposta_enviada` → `negociando`
  → `ganho` | `perdido` (com motivo da perda). Visualização em colunas (kanban simples) e em lista.
- **Próximo follow-up**: data + nota por lead. Dashboard ganha card "Follow-ups de hoje/atrasados" e a
  lista de leads destaca os vencidos, no mesmo padrão visual de pagamento atrasado.
- **Histórico de interações** por lead: registro manual (data, canal, resumo). Sem integração com WhatsApp.
- **Converter lead em cliente**: ao marcar `ganho`, cria o cliente (e opcionalmente o projeto) já preenchidos
  com os dados do lead, mantendo o vínculo `cliente.lead_id` pra rastrear origem.
- Cliente existente também pode receber interações e follow-up (pós-venda, upsell), então a tabela de
  interações referencia lead **ou** cliente.

**Fora de escopo do CRM na v1:** disparo de mensagens, captura automática de lead de formulário/Instagram,
automações de e-mail, metas e relatórios de conversão, múltiplos vendedores.

**Ordem sugerida:** construir depois da Fase 2 estar em uso, antes da Fase 3 (integrações), porque não
depende de serviço externo e resolve dor diária (proposta esquecida).

**Como ficou implementado:**
- Tabelas `leads` e `interacoes` (interação referencia lead OU cliente); `clientes` ganhou `lead_id`, `proximo_followup`,
  `nota_followup`. Migração: `supabase/migrations/003_crm.sql`.
- `/leads`: funil em 4 colunas (novo, em_contato, proposta_enviada, negociando) + "Fechados" recolhido; `?ver=lista` e
  `?filtro=followup` (só follow-ups de hoje/atrasados). Card com follow-up atrasado ganha anel vermelho.
- `/leads/[id]`: dropdown de etapa inline (`SelectInline`), motivo da perda quando `perdido`, botão "Converter em cliente"
  (cria cliente com `lead_id`, marca `ganho`, redireciona pra `/projetos/novo?cliente=&servico=&valor=` pré-preenchido).
- `PainelRelacionamento` (`src/app/(app)/crm/`) é compartilhado entre lead e cliente: follow-up (feito / adiar 1 dia / 1 semana /
  reagendar) + timeline de interações. Ações genéricas recebem `Dono = { tipo: "lead" | "cliente", id }`.
- Única automação: registrar interação num lead `novo` move pra `em_contato` (reversível no dropdown).
- Dashboard: card "Follow-ups" (leads abertos + clientes com `proximo_followup <= hoje`), vermelho se > 0.

## Visual (2026-09-19): tema escuro do wireframe do Figma

- Referência: Figma `Starter File - Mayara`, node `4037:1230` ("Dashboard Wireframe Design"). É um template adaptado; trouxemos
  o layout e o clima, NÃO os itens de menu de template (E-mails, Relatórios, Tarefas) nem as cores de template (índigo `#7c86ff`,
  cinza `#6b7699`). Paleta é só a da marca (decisão da May).
- Tokens semânticos em `globals.css`: `--fundo` (lavanda-900), `--superficie` (lavanda-700), `--superficie-2` (lavanda-600),
  `--borda` (lavanda-400 a 55%), `--texto` (lavanda-50), `--texto-suave` (lavanda-100), `--texto-mudo`/`--texto-rotulo` (lavanda-200).
  No Tailwind: `bg-fundo`, `bg-superficie`, `border-borda`, `text-texto`, `text-texto-mudo` etc. Classe utilitária `.rotulo`
  (10px, caixa alta, tracking 1px) pra seções do menu, cabeçalhos de tabela e cards de métrica.
- Cards: radius 12px, borda fina, sem sombra. Inputs/botões: radius 8px. Botão primário rosa-600 sólido (não gradiente) no escuro.
- Estados no escuro usam tons claros pra legibilidade: sucesso `#5fe07a`, alerta `#ffc266`, falha `#ff8a8a` (texto); fundos com
  os tokens `sucesso/alerta/falha` em alpha. Atrasado continua `bg-falha` sólido com texto branco.
- Fontes: DM Serif Display itálico só nos títulos de página (h1); títulos de card em sans semibold; números de métrica em
  JetBrains Mono (`font-mono`), como no wireframe.
- Marca: `public/marca/` (logos e favicons enviados pela May, PNG transparente). `src/app/icon.png` e `apple-icon.png` são o
  favicon gradiente recortado (o PNG original tem sombra longa). O PNG `logo-gradiente.png` já traz "Desenvolvedora Web".
- Ícones do menu: `lucide-react`.

## Front-end final: transplante do protótipo do Figma Make (2026-09-19)

- Fonte da verdade visual: código exportado do Figma Make em `C:/Users/maahl/Documents/May/figma-make/src/`
  (App.tsx, Clients.tsx, Pipeline.tsx, Tasks.tsx, Financeiro.tsx, Reports.tsx, index.css). Link do protótipo:
  https://www.figma.com/make/TOOCF1MSmSFMaME432CI3p/Dashboard-Wireframe-Design. A May é designer e exigente com o front:
  ao mexer em tela, copiar classes/estrutura de lá, não inventar.
- Nomes das telas iguais ao Figma: Dashboard, Clientes, Pipeline (leads), Tarefas, Financeiro (pagamentos), E-mails e
  Integrações (em breve, desabilitados), Configurações. Projetos é o único acréscimo (briefing e contratos vivem lá).
- Etapas do Pipeline com os nomes do protótipo: Prospecção, Qualificação, Proposta, Negociação, Fechado (+ Perdido fora do kanban).
  Valores no banco continuam novo/em_contato/proposta_enviada/negociando/ganho/perdido.
- Regras da May pro protótipo: (1) animação de entrada nas telas: recharts anima os gráficos ao montar + classe `.entrar`
  (fade/slide 350ms) nos blocos; (2) filtros no topo de cada seção são o menu hambúrguer `FiltroMenu` (escreve na URL),
  nunca fileira de botões; (3) Tarefas tem Dia (agrupado como o Make) / Semana (7 colunas) / Mês (calendário).
- Primitivos em `src/components/ui/primitivos.tsx` (Header, Subbar, Card, KpiCard, Pill, Avatar, Busca, Th/Td/Tr, campos),
  `modal.tsx` (Modal, Escolha), `filtro-menu.tsx`, `select-inline.tsx`. Cores literais (#231431, #311C45, #968F88…) são
  propositais: batem 1:1 com o export do Make. Aliases `brand-*`/`dark-*`/`warm-*` no `globals.css` apontam pros tokens do guia.
- Layout: `flex h-screen`, sidebar 224px, `main` sem scroll; cada tela é `flex flex-col h-full` com Header fixo e conteúdo rolável.
- Formulários de criação/edição são modais (padrão NewTaskModal). `?novo=1` / `?nova=1` na URL abre o modal (usado pelos atalhos).
- Tarefas: tabela `tarefas` + `leads.prioridade` na migração `004_tarefas_prioridade.sql`. `supabase/RODAR-AGORA.sql` = 002+003+seed+004.
- `Reports.tsx` (Relatórios) do Make ainda não foi transplantado: candidato pra Fase 3 junto com "Ver NF"/exportar CSV.

## Estado em 2026-09-20 (handoff)

- Tudo conferido no navegador com dados fictícios: Dashboard, Clientes (+ painel lateral), Pipeline, Tarefas (dia/semana/mês),
  Financeiro, Projetos (abas). Build de produção passa.
- Banco Supabase (projeto cpetvyyqlufuloelojgd): schema.sql + migrações 002, 003, 004 + seed já rodados. May já cadastrou
  um cliente real (BuilDesk) no meio dos fictícios; ao limpar o seed, preservar o que não tem id `a0…/b0…/c0…`.
- GitHub: https://github.com/umayaralima/gestao-may (main). Vercel: deploy sendo configurado pela May
  (preset Next.js, root vazio, 3 env vars). Depois do deploy: Supabase → Authentication → URL Configuration → Site URL.
- Próximos passos combinados: (1) May usa o sistema publicado e manda acertos visuais em lote; (2) Relatórios a partir de
  `figma-make/src/Reports.tsx`; (3) limpar dados fictícios; (4) Fase 3 (InfinitePay, Autentique).

## Responsividade + Configurações (2026-09-20)

- Responsivo: `src/components/app-shell.tsx` (sidebar vira gaveta abaixo de `lg`, barra superior com hambúrguer). Header/Subbar
  quebram linha; KPIs `grid-cols-2 xl:grid-cols-4`; blocos de 3 colunas `lg:grid-cols-3`; tabelas em `overflow-auto` com `min-w`;
  painel lateral de Clientes vira overlay no celular. `FiltroMenu` renderiza por portal (`position: fixed`), imune a `overflow`.
- Configurações (Make `Configuracoes.tsx`, colado pela May no chat; ver `figma-make/src/Configuracoes.tsx.md`): nav lateral de abas
  Perfil / Empresa / Pipeline / Financeiro / Serviços / Segurança em `src/app/(app)/configuracoes/configuracoes.tsx`.
  Adaptado pro uso único: sem Notificações (entra junto com a integração de E-mails/Gmail na Fase 3), Segurança só troca de senha
  (confere a atual via `signInWithPassword`), sem 2FA/sessões/excluir conta. Etapas do pipeline continuam fixas (só leitura).
- Tabela `configuracoes` (linha única, id=1) na migração `005_configuracoes.sql`; leitura por `getConfiguracoes()` em
  `src/lib/configuracoes.ts` (cai nos padrões se a migração não rodou). Onde cada campo age: `nome`/`titulo` → rodapé da sidebar;
  `meta_mensal` → barra no card "Receita do mês" do Dashboard; `dias_negocio_parado` → ⚠ no card do Pipeline;
  `dias_aviso_vencimento` → pílula "Vence em Nd" no Financeiro; `forma_pagamento_preferida` → padrão dos modais de lançamento/pago.
- `cn()` não usa tailwind-merge: pra sobrescrever largura de um primitivo, passe prop (ex.: `largura=` no Input de Configurações).

## Produção pós-fechamento (2026-09-20)

- Decisão da May: um sistema só, com duas zonas — Pipeline/Clientes (comercial) e Projetos (produção); Tarefas e Financeiro
  atravessam as duas. Nada de sistema separado de CRM.
- Tarefas (migração 006): `tarefas.projeto_id` (vínculo "Projetos" no formulário, antes de Clientes/Pipeline) e tabela
  `categorias_tarefa` (nome único, grupo comercial/producao/outro, ícone, ordem). `tarefas.categoria` guarda o NOME (como
  `projetos.tipo`); renomear propaga. Editável em Configurações → Listas. Constantes CATEGORIAS_TAREFA foram removidas.
- Página do projeto: card "Tarefas do projeto" (progresso + checkbox) e passo "Tarefas" no Andamento; `/tarefas?nova=1&projeto=<id>`.
- Clientes (migração 007): campos `documento`, `endereco`, `instagram`, `site`, `contato_preferido`, `acessos`. Modal `lg` em 3 blocos.
- Fase do cliente calculada em `src/lib/fase-cliente.ts` (em_andamento / entregue / concluido / sem_projeto), pilula no header,
  coluna "Fase" e filtro na lista. "Concluído" = banco de clientes finalizados. `status` ativo/inativo continua manual (arquivar).
- `/clientes/[id]` tem abas `?aba=geral|relacionamento|financeiro`: geral = cadastro + projetos com progresso das etapas + próximas
  tarefas; relacionamento = PainelRelacionamento (follow-up/interações); financeiro = parcelas de todos os projetos.
- Próximo (camada 2): `etapas_modelo` por tipo de serviço → gerar tarefas de produção ao aprovar o projeto; aba Etapas no projeto.
- Camada 2 (migração 008): `etapas_modelo` (tipo_projeto, nome, categoria, dias_apos_inicio, ordem) + `tarefas.ordem`.
  `gerarEtapasDoModelo(projetoId)` cria as tarefas (prazo = data_inicio + dias) só se o projeto não tem etapas; aba **Etapas** em
  `/projetos/[id]?aba=etapas` (`etapas-projeto.tsx`: progresso, checklist ordenado, gerar, etapa avulsa). Banners de sugestão na
  página do projeto: aprovado sem etapas → "ver etapas"; etapas começaram → "Em desenvolvimento"; todas feitas → "Em revisão".
  Editor das etapas padrão em Configurações → Listas (`etapas-modelo.tsx`). Dashboard tem card "Produção" (projetos em andamento
  com progresso, próxima etapa e atrasadas). Renomear tipo de serviço/categoria propaga pra `etapas_modelo`.
- Relatórios (`/relatorios`, Reports.tsx do Make): visões Visão geral / Receita / Funil / Produção (Produção no lugar de "Equipe";
  "Clientes sem contato" no lugar de "Risco de churn"; "por tipo de serviço" no lugar de "por segmento"). `?ver=` e `?periodo=`
  (3m/6m/12m/tudo) na URL; cálculo todo em `relatorios/page.tsx` (server), contrato de dados em `relatorios/tipos.ts` — constantes
  usadas pelo server NÃO podem viver no arquivo "use client". Funil = leads criados no período que passaram por cada etapa;
  ciclo = criado_em → atualizado_em dos ganhos; prazo médio = data_inicio → última etapa concluída. "Exportar PDF" = window.print().
- Seed limpo em 2026-09-20 (`supabase/limpar-seed.sql`); a May também apagou o BuilDesk. Base zerada, configurações preservadas.

## Fase 3 — integração 1: resumo diário + agenda (2026-09-29)

- Ordem combinada das integrações: (1) resumo diário por e-mail + feed iCal; (2) proposta/contrato em PDF → Autentique;
  (3) InfinitePay (link de cobrança); (4) formulário do site + ManyChat → Pipeline; (5) e-mails via IMAP (tela E-mails);
  (6) NF, WhatsApp oficial e Instagram completo só quando o volume justificar (dependem de aprovação de terceiros).
- Migração 009: `configuracoes.resumo_diario/resumo_email/agenda_token` + tabela `envios_resumo` (um registro por dia, unique).
- **Chave de serviço**: cron e feed iCal rodam sem sessão, então usam `SUPABASE_SERVICE_ROLE_KEY` via `src/lib/supabase/admin.ts`
  (env só de servidor na Vercel, nunca NEXT_PUBLIC_, nunca commitada). A regra "a sb_secret_ nunca vai no projeto" continua
  valendo pro código e pro chat; sem ela a alternativa seria abrir leitura anônima no RLS, o que é pior.
- `src/lib/resumo-diario.ts` monta o resumo (tarefas de hoje, atrasadas, follow-ups, cobranças até 7 dias, entregas até 7 dias) e
  gera o HTML; `src/lib/enviar-resumo.ts` decide se envia (respeita o toggle e o "já enviei hoje") e registra em `envios_resumo`.
  Envio pelo Resend via fetch (sem SDK): `RESEND_API_KEY`, `RESEND_FROM`.
- `vercel.json`: cron `0 10 * * *` (7h de Brasília) em `/api/cron/resumo-diario`, protegido por `CRON_SECRET` (Bearer).
- Feed iCal em `/api/agenda/[token]` (token = `configuracoes.agenda_token`, trocável na UI): tarefas com prazo + entregas de
  projeto como eventos de dia inteiro; concluídas entram como TRANSPARENT. `src/proxy.ts` deixou de interceptar `/api`.
- Configurações → aba **Notificações**: liga/desliga o resumo, e-mail de destino, "Enviar agora", último envio e o link do
  calendário (copiar / assinar no Google / gerar novo link).
- Em produção desde 2026-09-30: domínio `mayaralima.com.br` verificado no Resend (registros no subdomínio `send.` pela
  Hostinger, sem mexer no MX principal), `RESEND_FROM=Mayara Lima <sistema@mayaralima.com.br>`; envs na Vercel
  (SUPABASE_SERVICE_ROLE_KEY, RESEND_API_KEY, RESEND_FROM, CRON_SECRET, NEXT_PUBLIC_SITE_URL). "Enviar agora" testado, e-mail chegou.
  Conferência rápida sem login: `/api/agenda/<uuid falso>` deve dar 404 (não 503) e `/api/cron/resumo-diario` sem header deve dar
  401 (não 500) — se vier 503/500, falta env no servidor.

## Fase 3 — integração 2A: contrato gerado pelo sistema (2026-09-30)

- Modelos vieram dos .docx da May (`May/modelos de contratos/`): o corpo (cláusulas 1–16) é idêntico nos três, só mudam título,
  objeto (1.1) e o Anexo I. Por isso: corpo único em `configuracoes.contrato_corpo` + `modelos_contrato` por tipo de serviço
  (titulo, objeto, prazo_dias, prazo_extenso, anexo). Migração 010 importou Landing Page, Institucional e E-commerce;
  faltam Página de Vendas e Sistema (a May ainda vai escrever).
- Dados da contratada em `configuracoes`: razao_social, cnpj, endereco_empresa (com CEP 81170-110), cidade_foro, email_contratual.
- `src/lib/contrato.ts`: `renderizarContrato()` troca as {{variaveis}}, `porExtenso()` (regra do "e" antes do último grupo quando
  < 100 ou múltiplo de 100), `blocoPagamento()` monta a cláusula 6.2 a partir das parcelas reais do projeto (tipo, valor, %,
  vencimento, forma) — a May avisou que a forma de pagamento muda a cada projeto, então nada de opção fixa.
  No contrato usar `formatBRL`/`formatDate` (R$ 5.200,00 e 05/10/2026), não o `fmt`/`fmtData` das telas.
- O texto final é congelado em `contratos.documento` (markdown simples: `#`, `##`, `###`, `- `, `**`, `____`), com `numero`
  (001/2026 sequencial por ano), `dados` (jsonb com as opções) e `valor`. Mudar o modelo depois não altera contrato já gerado.
- PDF gerado no navegador com jsPDF (`src/lib/contrato-pdf.ts`), fonte Times, A4, paginação — evita fontes/binários em serverless
  e o mesmo Blob vai servir pro upload no Autentique (2B).
- UI: aba Contrato do projeto → card "Contrato do sistema" com **Gerar contrato** (modal: pagamento, hospedagem A/B, textos,
  licenças, representante, portfólio, testemunhas, Anexo editável) e, no contrato gerado, prévia + "Editar texto" + "Baixar PDF".
- Pendente do 2A: editor dos modelos em Configurações (hoje só via SQL). Depois vem 2B: Autentique.

## Fase 3 — integração 2B: Autentique (2026-09-30)

- Migração 011: `contratos.autentique_id`, `autentique_dados` (jsonb com o último retorno) e `atualizado_em`.
- `src/lib/autentique.ts`: GraphQL v2 em `https://api.autentique.com.br/v2/graphql` (sobrescrevível por `AUTENTIQUE_API_URL`),
  header `Authorization: Bearer $AUTENTIQUE_TOKEN`. `criarDocumentoAutentique` usa multipart (operations/map/file) conforme a
  spec de upload do GraphQL; `consultarDocumentoAutentique` lê `signatures { signed rejected viewed link { short_link } }`.
- Fluxo: o PDF é gerado no navegador (jsPDF) → base64 → server action `enviarParaAssinatura` → upload no Autentique →
  salva id, link do signatário, status `enviado` e data. Signatários: cliente (e-mail do cadastro) e a contratada, ambos SIGN.
  Limite de 5 MB no plano gratuito; `next.config.ts` subiu o bodySizeLimit das server actions pra 6mb.
- Retorno automático: webhook em `/api/webhooks/autentique` (evento `document.finished` etc.), validado por HMAC-SHA256 no header
  `x-autentique-signature` com `AUTENTIQUE_WEBHOOK_SECRET`; quando todos assinam, contrato vira `assinado` com data e o banner
  de "aprovar projeto" aparece sozinho. Botão "Atualizar status" faz a mesma coisa sob demanda (fallback se o webhook falhar).
- UI: no contrato gerado, botões "Enviar pra assinatura" / "Atualizar status" e a lista de assinantes com situação e link.
- Testado em produção em 2026-09-30: "Testar conexão" verde e um contrato enviado/assinado de ponta a ponta num cliente de teste.

## Fase 3 — integração 3: InfinitePay (2026-09-30)

- Migração 012: `configuracoes.infinitepay_handle` (InfiniteTag, sem o $) e, em `pagamentos`, `link_pagamento`, `link_slug`,
  `link_criado_em`, `transaction_nsu`, `recibo_url`.
- `src/lib/infinitepay.ts`: `POST https://api.checkout.infinitepay.io/links` (handle, items em CENTAVOS, order_nsu, webhook_url,
  redirect_url, customer) e `POST /payment_check`. **A API não usa token nem assina o webhook** — por isso o `order_nsu` é o uuid
  do pagamento, a URL do webhook leva `?s=$INFINITEPAY_WEBHOOK_SECRET` e o webhook SEMPRE confirma em `payment_check` antes de
  dar baixa. Responder 400 faz a InfinitePay reenviar depois (usado quando a confirmação ainda não propagou).
- UI: coluna "Cobrança" no Financeiro com gerar link, copiar, mandar no WhatsApp (mensagem pronta), conferir pagamento e remover
  link; parcela paga por lá mostra "Ver recibo". Baixa automática pelo webhook, com o botão de conferir como plano B.
- Campo do InfiniteTag em Configurações → Financeiro.

## Permuta + entrada de leads (2026-10-02)

- A May pediu pra adiar a InfinitePay (código já está pronto, falta a migração 012 e o handle) e priorizar o CRM:
  precisa atrair cliente rápido. O único cliente ativo hoje é de permuta.
- Migração 013: `permuta` entra em FORMAS_PAGAMENTO (o check de `configuracoes.forma_pagamento_preferida` foi refeito);
  `leads.entrada` ('formulario' | 'manychat' | 'manual') e `leads.mensagem`; `configuracoes.leads_token` (uuid, trocável na UI);
  tabela `entradas_lead` (log das chamadas da API pública, pra depurar integração sem abrir log da Vercel).
- `POST /api/leads` é a entrada pública: aceita JSON ou form-urlencoded, token em `?token=`, header `x-api-key` ou no corpo.
  Mapeia nomes de campo comuns (nome/name, whatsapp/telefone/phone, mensagem/message…), tem honeypot, e exige nome + um contato.
  Lead cai em `novo` com prioridade alta e follow-up pra hoje; se já existe lead aberto com o mesmo e-mail/WhatsApp, registra
  interação e atualiza o follow-up em vez de duplicar o funil. Sempre avisa por e-mail (Resend) com link pro pipeline.
- Configurações → aba **Integrações**: endereço pronto pra copiar, instruções do Elementor (ação Webhook) e do ManyChat
  (External Request), botão de gerar novo endereço e lista das últimas chamadas recebidas.

## Propostas (2026-10-19)

- Pedido da May: incluir envio/criação de proposta e seguir fechando as lacunas pro sistema ficar completo.
  Mapa das lacunas levantado: proposta (feito), tabela de preços, portal do cliente, upload no briefing, registro de aprovações,
  despesas, cobranças recorrentes, pedido de depoimento, tarefas de garantia, modelos de mensagem, busca global, exportar CSV.
  Ordem acordada: proposta → despesas → portal do cliente → recorrências → modelos de mensagem.
- Migração 014: `configuracoes.proposta_corpo` (markdown com {{variaveis}}) e `proposta_validade` (dias); tabela `propostas`
  (numero P-001/2026, lead_id OU cliente_id, tipo_projeto, titulo, documento congelado, dados jsonb, valor, prazo_extenso,
  validade, status rascunho/enviada/aceita/recusada/expirada, token uuid, enviada_em, vista_em, respondida_em, resposta_cliente).
- `src/lib/proposta.ts`: `renderizarProposta()` no mesmo padrão do contrato; `escopoDoModelo()` extrai "O QUE ESTÁ INCLUSO",
  "MATERIAL" e "NÃO ESTÁ INCLUSO" do Anexo I do `modelos_contrato` — o que foi proposto é o que vai pro contrato;
  `CONDICOES` (50/50, entrada+2x, entrada+3x, à vista, cartão) montam a cláusula de pagamento a partir do valor.
- Página pública **/p/[token]** (fora do grupo `(app)`; `src/proxy.ts` agora ignora `api` e `p/`): cliente lê, aceita ou pede
  ajuste com observação. Aceite move o lead pra `negociando`, marca follow-up, registra interação e avisa a May por e-mail.
  Rascunho não abre por link; vencida mostra aviso; `vista_em` registra a primeira abertura (aparece como "Aberta pelo cliente").
- Telas: botão **Nova proposta** no header do lead (prazo e escopo vêm do tipo de serviço), cartão da proposta na página do lead
  e tela **/propostas** com KPIs (aguardando, aceitas, taxa de aceite, quantas foram abertas) e filtro por situação.
  PDF reaproveita `gerarPdfContrato`.
- Formulário do site da May (Elementor, 10 campos): IDs combinados `nome`, `whatsapp`, `email`, `empresa`, `segmento`,
  `servico`, `prazo`, `investimento`, `origem`, `horario`. O Elementor manda `form_fields[<id>]` — `normalizar()` na rota de
  leads desempacota esse formato (e `fields[]`, `data[]`, objeto aninhado). Migração 015: `leads.respostas` (jsonb) guarda
  qualquer campo que não vira coluna, com rótulo legível; aparece no bloco "Respostas do formulário" da página do lead.
  Faixa de investimento só vira `valor_estimado` quando é número limpo (texto tipo "3 a 5 mil" fica nas respostas).
- **Importante (2026-10-20):** o Elementor envia o RÓTULO como chave ("Qual o segmento do seu negócio?"), não o ID do campo —
  renomear ID no Elementor não muda nada. Por isso `pegar()` normaliza a chave (sem acento, minúscula) e procura em duas
  passadas: nome exato e depois palavra contida no rótulo; `META` descarta Date/Time/form_id/Page URL/User Agent etc.
  "Nome do negócio + @ do Instagram" vem num campo só: o @ vira `instagram` e o resto vira `empresa`.
  O webhook responde SEMPRE 200 (status de erro faz o Elementor travar o envio do visitante) e o e-mail sai em `after()`.
  A lista em Configurações → Integrações mostra os campos recebidos de cada chamada — é por ali que se depura formulário novo.
- **Desempenho (2026-10-19):** o diagnóstico mostrou função em `iad1` e 371ms por consulta — banco (Supabase) longe da função.
  `vercel.json` passou a fixar `"regions": ["gru1"]` (São Paulo). Se um dia o projeto Supabase mudar de região, mudar aqui também.
  Antes disso já foram cortadas duas idas de auth por página (proxy e layout usam `getClaims`) e o `getConfiguracoes` ganhou
  `cache()` por request. `/api/diagnostico?token=<leads_token>` mede latência e região a qualquer momento.
  Depois do gru1: 89ms por consulta (era 371). O resto era handshake a cada chamada — `src/instrumentation.ts` configura um
  Agent do undici com keep-alive como dispatcher global (vale pra Supabase, Resend, Autentique e InfinitePay).
  A página do projeto deixou de fazer uma segunda rodada de consulta só pra buscar o modelo de contrato.

## Despesas (2026-10-20)

- **Migrações 014, 015 e 016 rodadas no Supabase em 2026-10-20**, pelo consolidado `supabase/RODAR-014-016.sql`
  (versão idempotente das três, com um `select` de conferência no fim). O SQL Editor mostra o aviso "Potential issue
  detected" por causa dos `drop policy if exists` — é falso positivo: cada um é seguido do `create policy` idêntico,
  e o script não tem `drop table`, `drop column`, `delete` nem `truncate`. Propostas e Despesas saíram do limbo.
- Migração 016: `categorias_despesa` (lista editável, com ícone) e `despesas` (descricao, categoria, valor, data,
  `pago_em` null = a pagar, forma_pagamento, fornecedor, `projeto_id` opcional = custo direto do projeto,
  `recorrente` + `periodicidade` + `recorrencia_ate`, `origem_id` = molde que gerou a ocorrência).
- Financeiro ganhou abas `?aba=entradas|saidas|resumo` (entradas é a tela antiga, intocada).
  **Saídas**: tabela de despesas com marcar pago, editar e excluir; o modal tem recorrência e vínculo a projeto.
  **Resumo**: entrou × saiu por mês (barras), lucro mês a mês (área) e tabela — é o que responde "sobrou quanto?".
- Recorrência: `src/lib/recorrencias.ts` lança as ocorrências vencidas a partir do molde (`recorrente = true`), sem duplicar
  (usa `origem_id` + última data) e respeitando `recorrencia_ate`. Roda no cron diário, antes do resumo.
  O mesmo mecanismo vai servir pras cobranças recorrentes (próximo item da fila).
- **Sidebar recolhível (2026-10-20):** botão de seta no cabeçalho da sidebar (só em `lg+`) alterna entre 224px e 68px
  (só ícones, com `title` como tooltip; a logo vira o símbolo `favicon-gradiente.png`). O estado fica em
  `document.documentElement.dataset.sidebar` + `localStorage`, aplicado por um script inline no `<head>` do root layout —
  por isso **o CSS faz todo o trabalho** (`.sidebar`, `.sidebar-texto`, `.sidebar-item`, `.sidebar-cabecalho`,
  `.sidebar-rodape`, `.sidebar-logo-*` em `globals.css`), sem estado no React: zero flash no carregamento e nenhum risco de
  divergência de ESTADO entre servidor e cliente. No celular a sidebar continua sendo gaveta e ignora o recolhimento (media query).
  **Correção (2026-10-20):** a frase acima era otimista quanto ao DOM. O script escreve `data-sidebar` no `<html>` antes da
  hidratação, então o atributo existe no cliente e não no HTML do servidor, e o React avisava de mismatch em TODA página
  (inclusive `/login`). Não havia bug — o aviso diz "won't be patched up" e o valor do cliente é mantido —, mas aviso fixo
  no console esconde erro de verdade. Resolvido com `suppressHydrationWarning` no `<html>` (`src/app/layout.tsx`), que é
  exatamente o caso de uso do atributo: elemento mexido por script pré-hidratação. Ele vale só um nível, então mismatch
  real nos filhos continua aparecendo. Conferido no navegador nos dois estados (expandida e recolhida): console limpo.

## Modelos de mensagem (2026-10-20)

- Escolhido pela May como próximo passo depois das migrações, com o critério "o que devolve mais tempo por semana"
  (o portal do cliente ficou na fila, sem data). Ordem recomendada do que sobrou: tabela de preços → cobranças
  recorrentes → editor dos modelos de contrato → busca global.
- Migração 017: `modelos_mensagem` (nome único, `situacao`, `canal`, `assunto`, `corpo`, `ordem`, `ativo`) + biblioteca
  inicial de 14 modelos. A `situacao` (lead/proposta/cobranca/projeto/cliente/outro) é o que decide em QUE TELA o modelo
  aparece e QUAIS variáveis existem — é a chave do desenho todo.
- `src/lib/mensagem.ts` (roda no cliente também): `SITUACOES`, `CANAIS`, catálogo de variáveis por situação,
  `renderizarMensagem()`, `variaveisVazias()`, `linkWhatsApp()`, `linkEmail()`. Mesmo motor de `{{variaveis}}` do contrato
  e da proposta, com uma diferença: **mensagem não é congelada** — renderiza, a May revisa, manda, acabou. O que fica é a
  interação. Variável sem valor vira "" e a linha dela some, pra não deixar buraco no meio do texto.
  `src/lib/modelos-mensagem.ts` é o lado servidor (`getModelosMensagem` em `cache()` por request, `modelosDaSituacao`).
- `src/components/mensagem/botao-mensagem.tsx`: o botão 💬 Mensagem + modal (escolher modelo, texto já preenchido e
  editável, aviso das variáveis sem valor, Copiar / WhatsApp / E-mail). Com `dono`, chama `registrarEnvioMensagem`
  (nova action em `crm/actions.ts`) e grava a interação sozinho — é aí que mora a economia de tempo.
- Onde aparece: **lead** (`/pipeline/[id]`, modelos de lead + proposta quando existe proposta enviada), **parcela**
  (Financeiro, ao lado dos botões de cobrança, só em parcela não paga), **cliente** (`/clientes/[id]`) e **projeto**
  (`/projetos/[id]`). Editor em **Configurações → Mensagens**, agrupado por situação, com a ajuda das variáveis embutida.
- `BotaoMensagem` devolve `null` quando não há modelo ativo na situação — por isso o sistema não quebra enquanto a 017
  não roda; a tela só não mostra o botão.

## Briefing respondido pelo cliente (2026-11-06)

- Pedido da May: o briefing de site que ela escreveu (49 perguntas, 7 seções + blocos A/B/C) entra no sistema pra ser
  **enviado ao cliente**. Substitui o briefing antigo — os 9 campos fixos que ela mesma preenchia saíram da tela
  (`briefing-form.tsx` apagado, `salvarBriefing` e `briefingSchema` removidos de `projetos/actions.ts`); as COLUNAS
  antigas continuam em `briefings` pra não perder o que já estava gravado.
- Migração 018: `briefing_perguntas` (chave única, secao, bloco, texto, ajuda, tipo, obrigatoria, ordem, ativa) com as
  49 perguntas; `briefings` ganhou `token`, `status` (rascunho/enviado/respondido), `respostas` jsonb, `enviado_em`,
  `vista_em`, `respondido_em`, `atualizado_em`; `configuracoes.briefing_intro` guarda o texto de abertura.
- **`chave` é o identificador estável das respostas**, não o id. Reordenar, renomear ou reescrever uma pergunta não
  perde o que o cliente respondeu. Mesma ideia das `{{variaveis}}` do contrato.
- **"Não sei responder" é uma resposta, não um branco.** A May avisou que muito cliente não sabe quem é a própria
  persona. Então `respostas` é `{ "<chave>": { "t": "texto", "ns": true } }`: em branco = "não chegou lá",
  `ns` = "isso a gente constrói junto". Na aba do projeto o "não sei" aparece destacado em âmbar — é o mapa de onde
  ela precisa entrar. No progresso, "não sei" conta como respondida: penalizar a barra desencorajaria o botão,
  que é justamente o que dá o sinal útil.
- **Só 3 obrigatórias** (nome do negócio, WhatsApp do botão, e-mail do formulário) e elas não aceitam "não sei".
  O resto é opcional, por decisão da May: ela orienta o cliente a responder o máximo que conseguir.
- Blocos em `src/lib/briefing.ts`: A (landing/vendas) e B (e-commerce) saem de `projetos.tipo`, por palavra contida e
  sem acento, pra sobreviver à May renomear o tipo de serviço em Configurações. C (identidade visual) aparece quando
  o cliente responde "não" em `tem_identidade` — condicional em resposta, não em tipo.
- Página pública **/b/[token]** (fora de `(app)`; `src/proxy.ts` agora ignora `api`, `p/` e `b/`). **Salva campo a
  campo no blur**, sem botão de salvar: são 49 perguntas, ninguém termina de uma vez, e perder o digitado é o que faz
  o briefing nunca voltar. Grava por chave dentro do jsonb, então duas abas não se sobrescrevem inteiras.
  Barra de progresso fixa no topo; rascunho não abre por link; `vista_em` marca a primeira abertura.
- Aba Briefing do projeto (`briefing-cliente.tsx`): gera/copia/revoga o link, mostra situação e progresso, lista as
  respostas por seção e deixa a May completar na mão o que ouvir por WhatsApp (`ajustarRespostaBriefing`).
- No envio, e-mail pro Resend em `after()` com o briefing em texto; as obrigatórias são conferidas NO SERVIDOR
  (o botão desabilitado é conveniência, não garantia).
- A pergunta 24 pede link de pasta do Drive em vez de upload — por isso o briefing funciona inteiro sem o Supabase
  Storage, que segue sem uso no sistema. A pergunta 32 ("quem aprova as etapas") é o dado que falta pro registro
  de aprovações, quando ele entrar.
- Pendente: editor das perguntas em Configurações (hoje só por SQL) — a May vai querer reescrever depois dos
  primeiros clientes reais.

## Seed de demonstração (2026-11-13)

- A May precisa mostrar o sistema (prints, demonstração ao vivo) e a base real está quase vazia. `supabase/seed-demo.sql`
  cria 7 clientes, **9 projetos** (um em cada fase, incluindo dois projetos do mesmo cliente e um upsell), 8 leads
  (um em cada etapa do pipeline, com um follow-up atrasado pro anel vermelho aparecer), 3 propostas (enviada / aceita /
  aguardando), 5 contratos (4 assinados + 1 esperando assinatura), 14 parcelas (pagas, a receber e uma vencida),
  14 despesas (5 recorrentes + avulsas dos últimos 3 meses, 2 com custo direto de projeto), 32 tarefas
  (25 etapas de produção ordenadas em 3 projetos + 7 avulsas na agenda) e 10 interações.
- **Todas as datas são relativas a `current_date`** — o seed nunca "envelhece", pode ser usado em qualquer mês.
- **Todo id começa com `dddddddd-`** e é fixo. `supabase/limpar-demo.sql` apaga por esse prefixo, na ordem filho→pai,
  sem tocar em nada real. O seed é idempotente (`on conflict (id) do nothing`), pode rodar duas vezes.
- Os textos das 3 propostas já vão congelados em `propostas.documento`, no mesmo markdown que `renderizarProposta()`
  gera — por isso o PDF e a página pública `/p/[token]` funcionam nas propostas fictícias.
- Contratos de demonstração usam os números 001/2026 a 005/2026 e as propostas P-001 a P-003/2026. Como o sistema
  numera por `max + 1` do ano, o primeiro contrato real depois do seed vai sair como 006/2026. Não quebra nada, só
  pula número — se incomodar, limpar o seed antes de emitir contrato real.
- **Parte 4 (`supabase/seed-demo-briefings.sql`, 2026-11-17):** dois briefings de cliente com token fixo —
  Doce Encanto **respondido** (45 das 49, com 3 "não sei responder" e `tem_identidade = "nao"`, o que ativa o bloco C
  de identidade visual na página pública) e Marques & Alves **enviado e aberto**, ainda em branco. Serve pra demonstrar
  os dois estados sem depender de ninguém responder. O `select` no fim imprime os links públicos (`/p/` e `/b/`).
- O que já demonstra sozinho com o seed, sem configurar nada: resumo diário ("Enviar agora" em Configurações →
  Notificações monta o e-mail com as tarefas e cobranças fictícias), feed iCal, aceite de proposta em `/p/[token]`,
  briefing em `/b/[token]`, modelos de mensagem e Relatórios. O que NÃO funciona no fictício: "Atualizar status" do
  Autentique num contrato de demonstração (o `autentique_id` não existe lá) e link de cobrança InfinitePay (sem handle).
  Pra mostrar contrato com PDF de verdade, gerar um no projeto 9 (LP de implantes) — é o único sem contrato.

## Portal do cliente (2026-11-18)

- Escolhido pela May como próximo passo depois do briefing. Fecha o ciclo: a proposta (`/p/`) traz o cliente, o
  briefing (`/b/`) colhe o conteúdo e o portal (`/c/`) acompanha a produção até a entrega.
- Migração 019: `projetos.portal_token` (unique parcial, só onde não é nulo) + `portal_liberado_em` + `portal_vista_em`;
  tabela `aprovacoes` (projeto_id, titulo, descricao, link, status aguardando/aprovado/ajuste, comentario_cliente,
  decidido_por, decidido_em).
- **Token nulo = portal não liberado ou revogado.** `liberarPortal` não troca token já existente (o link que o cliente
  salvou continua valendo); trocar e revogar são ações separadas e conscientes. Revogar NÃO apaga as aprovações — elas
  são o registro de quem aprovou o quê, e isso não se apaga junto com um link.
- **"ajuste" não é recusa.** É o cliente pedindo mudança: ela corrige e usa "Pedir aprovação de novo" no mesmo pedido,
  em vez de abrir outro cartão. Por isso o Passo "Portal" na Visão geral fica em alerta quando há `ajuste` (ação dela)
  e só informativo quando há `aguardando` (ação do cliente).
- **`decidido_por` é registro, não autenticação.** O cliente digita o nome ao aprovar porque ele repassa o link pra
  sócio ou cônjuge; serve pra ela saber com quem falou quando alguém disser "eu não aprovei isso".
- **O portal não mostra prazo de etapa** (`etapasDoPortal` em `src/lib/portal.ts`): prazo de etapa é planejamento
  interno e muda conforme o material chega — mostrar viraria cobrança ("você disse dia 12"). O cliente vê as etapas
  feitas com data, a primeira pendente como "em andamento agora", o resto como "a fazer", e a data de entrega do
  projeto no cabeçalho. `FASE_CLIENTE` traduz o status pra linguagem dele ("em_revisao" → "Em revisão: ajustes finais
  antes de publicar").
- Projeto `cancelado` está em `PORTAL_FECHADO`: o link para de abrir (404), sem precisar revogar na mão.
- Recado e material do cliente entram em `interacoes` com canal `'portal'` (a coluna é texto livre, sem check), então
  aparecem na timeline do cliente junto com WhatsApp e e-mail — sem tabela nova e sem um "chat" pra ela acompanhar.
  Material é link de pasta do Drive, mesma decisão da pergunta 24 do briefing: o Supabase Storage segue sem uso.
- Toda ação pública confere que o id veio DESTE projeto (`.eq("projeto_id", projeto.id)`) antes de gravar, e o update
  de decisão repete `.eq("status", "aguardando")` pra duas abas não decidirem duas vezes. O e-mail de aviso sai em
  `after()`, como no briefing.
- `src/proxy.ts` agora ignora `api`, `p/`, `b/` e `c/`. Aba **Portal** em `/projetos/[id]?aba=portal`
  (`portal-cliente.tsx`): link com copiar/trocar/revogar, formulário de pedido de aprovação e a leitura do que o
  cliente respondeu, com o comentário de ajuste em destaque âmbar (é o briefing do retrabalho).
- Conferido com `tsc --noEmit`, `npm run lint` (0 erros) e `npm run build` — a rota `/c/[token]` entra no manifesto.
  Falta rodar a 019 no Supabase e testar no publicado.

## Tema claro (2026-11-18)

- Pedido da May: "uma versão light do sistema". Decidido com ela: **botão pra alternar** (não substituir o escuro,
  nem seguir o tema do sistema operacional — ela precisa escolher na hora de gravar vídeo ou tirar print), e as
  páginas públicas **abrindo claras, com botão** pro cliente trocar também.
- O transplante do Figma Make tinha deixado **1.248 cores literais em 52 arquivos**. Todas viraram token semântico
  (os tokens `--fundo/--superficie/--borda/--texto-*` já existiam desde 2026-09-19; o que faltava era dar a eles um
  segundo conjunto de valores). Agora **cor literal em `src/` é bug**, com três exceções documentadas abaixo.
- Tokens novos em `globals.css`: `--campo` (fundo de input/code), `--texto-apagado` (o antigo `#5A496A`),
  `--acento-texto` (o rosa da marca legível SOBRE o fundo do tema: claro no escuro, `rosa-700` no claro),
  `--sucesso-cor/--alerta-cor/--falha-cor/--info-cor` e `--serie-1..7`. A paleta da marca (`rosa-*`, `lavanda-*`)
  **não muda** entre temas — só os semânticos.
- A conversão foi mecânica, com regra por tipo de utilitário: `bg-` e `border-` do mesmo literal viram tokens
  DIFERENTES (`#311C45` era borda e realce ao mesmo tempo). Textos de estado em classe nomeada do Tailwind
  (`text-red-400`, `text-emerald-400`, `text-amber-400`…) também viraram token — em fundo branco eles sumiam.
  Fundos translúcidos `bg-white/4|5|8` viraram `bg-superficie-2`: branco a 5% não existe sobre branco.
- **Três lugares mantêm hex fixo de propósito:** (1) o HTML dos e-mails (`propostas/actions.ts`, `resumo-diario.ts`)
  — cliente de e-mail não entende `var()`; (2) os fundos/bordas translúcidos de estado (`bg-amber-500/10`), que
  funcionam nos dois temas; (3) o PDF (jsPDF), que não vê CSS.
- **`--serie-1..7` existe porque cor de gráfico não é semântica.** A conversão automática tinha jogado três tons de
  rosa diferentes no mesmo token, e séries vizinhas ficaram idênticas (duas barras iguais em "Atividade semanal",
  `em_contato` e `proposta_enviada` iguais no donut do Pipeline, e a paleta de 7 de Relatórios virando 7 iguais).
  As séries têm valores próprios por tema: no claro elas escurecem, porque lavanda clara sobre branco não se enxerga.
- Mecanismo: `data-tema` no `<html>`, escrito pelo script inline do `layout.tsx` antes do primeiro paint, igual à
  sidebar recolhível — o CSS faz o resto e o React não tem estado de tema. `src/components/botao-tema.tsx` só
  reescreve o atributo e grava no `localStorage`; **até o ícone do botão (sol/lua) troca por CSS**.
- **Sem escolha salva, o padrão vem da rota**: `/p/`, `/b/` e `/c/` nascem claras (leitura longa, o cliente imprime),
  o resto nasce escuro. **Nada de regex nesse script**: a barra invertida se perde na string e o script inteiro
  morre com SyntaxError — foi o que aconteceu na primeira tentativa, e junto com o tema caiu a sidebar recolhível,
  que depende do mesmo script. Comparar `location.pathname.slice(0, 3)` resolve sem escape nenhum.
- Marca: a May mandou o símbolo em duas versões (2026-11-18). `simbolo-gradiente.png` (fundo gradiente) no escuro e
  `simbolo-claro.png` (traço, transparente) no claro, trocados por CSS. A regra esconde SEMPRE o símbolo do tema
  oposto e nunca força `display:block` no certo — senão briga com a regra da sidebar, que é quem decide se o símbolo
  aparece. A logo completa (`logo-gradiente.png`) é roxa e serve nos dois fundos, não precisou de variante.
- No claro o `Card` ganha sombra discreta (classe `.cartao`), porque card branco sobre fundo quase branco some só
  com borda. No escuro segue sendo só borda, como manda o wireframe.
- Conferido no navegador nos dois temas (amostra temporária em `/b/teste`, já removida): primitivos, hierarquia de
  texto, pílulas, botões, campos, tabela, faixas de aviso, sidebar expandida e recolhida, login e os três gráficos
  do Dashboard. Console limpo em produção. **Não dá pra conferir as telas internas sem a senha dela** — ficou pra
  ela passar o olho no publicado.

## Modelo "Pacote Promocional" (2026-11-23)

- Primeiro cliente real fechado pelo sistema: **Gabriel**, com um pacote promocional de **R$ 997,00** (50% de
  entrada + 50% na entrega) vendido por indicação. A May fechou mais alguns na mesma condição, então o escopo
  virou modelo (migração 020) em vez de contrato avulso.
- Escopo do pacote: site institucional, Google Meu Negócio configurado, identidade visual básica (logo, paleta,
  tipografia), botão de WhatsApp, domínio e hospedagem inclusos por 12 meses e certificado SSL.
- **Por que é um modelo novo e não uma observação no "Institucional":** no Institucional, domínio, hospedagem,
  SSL e identidade visual estão todos na lista do que NÃO está incluso. Aqui estão inclusos. Misturar os dois
  num modelo só obrigaria a editar o Anexo em toda geração — que é exatamente o que o modelo existe pra evitar.
- Migração 020: o tipo de serviço `Pacote Promocional` (ordem 7), o `modelos_contrato` com objeto/anexo próprios
  (prazo padrão 20 dias úteis) e 11 etapas de produção em `etapas_modelo` — a identidade visual entra ANTES do
  layout do site, com aprovação própria, porque o site depende dela. O insert do modelo usa `on conflict do update`
  e o das etapas só roda se o tipo ainda não tiver etapas: dá pra rodar de novo sem duplicar.
- **Cláusula de renovação (seção 3 do Anexo):** findos os 12 meses, domínio e hospedagem passam a ser do cliente,
  com aviso 30 dias antes. Decidido com a May em 2026-11-23 — "incluso por 1 ano" sem dizer o que acontece no
  ano seguinte é o buraco que vira discussão quando chega a conta da renovação.
- O contrato do Gabriel foi preenchido à mão no .docx antigo (`May/Contrato - Gabriel.docx`) porque o modelo
  ainda não existia no sistema. Do próximo cliente desse pacote em diante, gerar pela aba Contrato do projeto.
- Dados da contratada que já estavam na 010 e foram reusados: razão social `59.367.167 MAYARA SABRINA DE LIMA`,
  CNPJ `59.367.167/0001-38`. Contato confirmado pela May em 2026-11-23: `contato@mayaralima.com.br` e
  WhatsApp `(41) 98446-1093`.

## Transições (2026-11-27)

- Pedido da May: as transições do [transitions.dev](https://transitions.dev/library.html) no sistema. A licença do
  repositório permite usar, copiar e modificar os snippets em projeto comercial — só proíbe revender a biblioteca.
  **Nada foi instalado**: as receitas foram lidas do repositório e reescritas no `globals.css` com os tokens de cor
  do sistema, então valem nos dois temas. (Existe uma skill oficial, `npx skills add Jakubantalik/transitions.dev`,
  se um dia quisermos o catálogo inteiro como referência do agente.)
- **Tokens de movimento** em `globals.css`: durações (`--duration-quick` 150ms a `--duration-slow` 400ms), easings
  (`--ease-smooth-out` para abrir/fechar, `--ease-in-out` para trocas), distâncias, escalas e desfoques.
  Duração no código é bug: referenciar o token.
- **Regra que atravessa tudo: abrir é mais lento que fechar** (250ms contra 150ms). Fechar devagar dá a sensação
  de sistema travando.
- O que ganhou transição, e o alcance de cada um:
  - **Modal** (`.t-overlay` + `.t-modal`) — todos os formulários do sistema. O fundo escurece em fade e o card
    cresce de 0,96 ao abrir; ao fechar, encolhe e some em 150ms.
  - **FiltroMenu** (`.t-dropdown`) — presente no topo de quase toda tela. Cresce a partir do canto do botão
    (`transform-origin`), não do centro.
  - **MensagemErro** (`.t-shake`) — dois pulsos curtos. O `key={String(children)}` é essencial: sem ele, o mesmo
    erro duas vezes não remonta o nó e o shake não repete, então tentar salvar de novo não dá sinal nenhum.
  - **Botão de tema** (`.t-icon-swap`) — sol e lua empilhados num grid, trocando com desfoque e escala.
    `display: none` não transiciona: era por isso que a troca piscava.
  - **`.entrar`** (animação de entrada das telas, pedido antigo da May) foi realinhada aos tokens: 12px de
    deslocamento com desfoque leve em 400ms, no lugar dos 6px sem desfoque.
- **`src/components/ui/usar-transicao.ts`** (`useAbrirFechar`) resolve os dois problemas de animar o que o React
  monta e desmonta: (1) `is-open` só entra no frame SEGUINTE à montagem, senão o elemento nasce no estado final e
  não há transição; (2) `fechar()` marca `is-closing`, espera a duração e só então avisa quem controla o estado —
  sem isso o React desmonta antes da saída rodar. O FiltroMenu não usa o hook porque quem controla o `aberto` é
  ele mesmo; a mesma lógica está inline lá, com um timer em `ref` pra dois cliques não reiniciarem a contagem.
- O `BotaoCancelar` fecha pelo **contexto** `FecharCtx` do Modal, não pelo `onClick` recebido — é o que faz o botão
  Cancelar animar igual ao X. Conferido antes: nos 4 usos o `onClick` é o mesmo `onClose`, então não muda
  comportamento. Fora de um Modal ele continua usando o `onClick`.
- Todo bloco termina com `@media (prefers-reduced-motion: reduce)` zerando transição e animação. Não é enfeite:
  quem marcou "reduzir movimento" no sistema operacional recebe o estado final direto.
- Conferido no navegador (amostra temporária em `/b/teste`, já removida) medindo o estado NO MEIO da animação:
  modal abrindo em 0,92 de opacidade e escala 0,997 (250ms) e fechando em 0,13 com escala 0,965 (150ms), com
  desmontagem limpa depois; dropdown a meio caminho com origem no canto; shake deslocando 5,2px; ícone do tema com
  sol saindo (opacidade 0,15 / blur 1,7px / escala 0,36) e lua entrando. Console limpo, build passa.
- **Ficou de fora de propósito:** sanfona e indicador de aba deslizante. O CSS chegou a ser escrito e testado, mas
  hoje não há seção colapsável no Pipeline e as abas são `<Link>` em server component (o indicador precisaria de
  medição no cliente). Entrariam como código morto. Próxima leva, junto com checkbox com traço desenhado, toggle
  com thumb elástico, tooltip no lugar do `title` da sidebar recolhida e número que gira nos KPIs.
