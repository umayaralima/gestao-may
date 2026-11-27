-- Pacote promocional (site institucional + Google Meu Negócio + identidade visual básica).
-- Veio do contrato fechado com o Gabriel, em novembro de 2026, e a May fechou mais alguns
-- na mesma condição por indicação — por isso virou modelo, e não contrato avulso.
--
-- Diferença para o modelo "Institucional": aqui domínio, hospedagem, SSL, Google Meu Negócio
-- e identidade visual ESTÃO inclusos. No Institucional, todos esses itens estão na lista do
-- que NÃO está incluso. Por isso são dois modelos e não um com observação.
--
-- Rodar no SQL Editor depois da 019. Pode rodar mais de uma vez.

-- 1) o tipo de serviço (as telas e os relatórios leem daqui)
insert into public.tipos_projeto (nome, ordem) values ('Pacote Promocional', 7)
on conflict (nome) do nothing;

-- 2) o modelo de contrato
insert into public.modelos_contrato (tipo_projeto, titulo, objeto, prazo_dias, prazo_extenso, anexo) values (
  'Pacote Promocional',
  'DESENVOLVIMENTO DE SITE INSTITUCIONAL, IDENTIDADE VISUAL E GOOGLE MEU NEGÓCIO',
  $obj$O presente contrato tem por objeto a prestação de serviços de desenvolvimento de um site institucional, na plataforma WordPress com o construtor de páginas Elementor, acompanhado da criação de identidade visual básica e da configuração do perfil do CONTRATANTE no Google Meu Negócio, conforme escopo técnico detalhado no Anexo I, parte integrante deste contrato.$obj$,
  20,
  $pz$20 (vinte) dias úteis$pz$,
  $anexo$## ANEXO I
### ESCOPO DO PROJETO

**Projeto:** {{projeto_nome}}
**Tipo:** Pacote promocional — site institucional, identidade visual e Google Meu Negócio
**Valor total:** {{valor}} ({{valor_extenso}})
**Prazo de desenvolvimento:** {{prazo_extenso}}, conforme Cláusula 4.
### 1. O QUE ESTÁ INCLUSO
- Site institucional com até [5] páginas: Início, Sobre, Serviços, [PÁGINA A DEFINIR] e Contato.
- Apresentação dos serviços e dos diferenciais da empresa, a partir do conteúdo fornecido pelo CONTRATANTE.
- Layout personalizado e responsivo para computador, tablet e celular.
- Botão de contato direto para o WhatsApp informado pelo CONTRATANTE.
- Registro de domínio escolhido pelo CONTRATANTE, incluso por 12 (doze) meses contados da data do registro.
- Hospedagem inclusa por 12 (doze) meses contados da publicação do site.
- Certificado SSL instalado e configurado, garantindo navegação segura (https) durante a vigência da hospedagem contratada.
- Configuração completa do perfil no Google Meu Negócio: dados de contato, endereço, categoria, horário de funcionamento, descrição da empresa e fotos fornecidas pelo CONTRATANTE.
- Identidade visual básica: logotipo, paleta de cores e tipografia da marca, com entrega dos arquivos em formato digital.
- SEO on-page básico: títulos, meta descrições, URLs amigáveis e sitemap.
- Publicação do site no ar, no domínio contratado.
### 2. TEXTOS DO SITE
☐ Fornecidos pelo CONTRATANTE.
☐ Redação (copy) pela CONTRATADA, com base no briefing, dentro das rodadas de revisão da Cláusula 5.
### 3. RENOVAÇÃO APÓS O PRIMEIRO ANO
- Findo o prazo de 12 (doze) meses, a renovação do domínio e da hospedagem passa a ser de responsabilidade do CONTRATANTE, mediante novo acordo entre as partes.
- A CONTRATADA avisará o CONTRATANTE com antecedência mínima de 30 (trinta) dias do vencimento.
### 4. MATERIAL A SER FORNECIDO PELO CONTRATANTE
- Formulário de briefing preenchido.
- Textos de cada página, caso não tenha sido contratada a redação.
- Fotos do negócio, da equipe e dos serviços, inclusive as que serão usadas no Google Meu Negócio.
- Referências visuais para a criação da identidade visual (marcas que admira, cores e sensação desejada).
- Dados de contato, endereço, horário de funcionamento e links das redes sociais.
- Acesso ao perfil do Google Meu Negócio, quando já existir, ou os dados para a verificação do novo perfil.
### 5. O QUE NÃO ESTÁ INCLUSO
- Manual de marca completo, aplicações em papelaria, embalagens ou uniformes.
- Produção de fotos e vídeos.
- Redação de textos, salvo se assinalada no item 2.
- E-mails corporativos e automações de e-mail marketing.
- Gestão de redes sociais, criação de anúncios e gestão de tráfego pago.
- Gestão contínua do perfil no Google Meu Negócio (postagens, respostas a avaliações) após a configuração inicial.
- Licenças premium de temas e plugins, salvo previsão expressa neste Anexo.
- Manutenção, atualizações e alterações após o período de suporte da Cláusula 11.
- Loja virtual, área de membros, blog com produção de artigos e integrações com sistemas externos.$anexo$
)
on conflict (tipo_projeto) do update set
  titulo = excluded.titulo,
  objeto = excluded.objeto,
  prazo_dias = excluded.prazo_dias,
  prazo_extenso = excluded.prazo_extenso,
  anexo = excluded.anexo;

-- 3) etapas de produção do pacote (o sistema gera o checklist quando o projeto é aprovado).
-- Só insere se o tipo ainda não tiver etapas, pra não duplicar se rodar de novo.
insert into public.etapas_modelo (tipo_projeto, nome, categoria, dias_apos_inicio, ordem)
select v.tipo, v.nome, v.cat, v.dias, v.ordem
from (values
  ('Pacote Promocional'::text, 'Reunião de briefing'::text,                'Briefing'::text,             0,  1),
  ('Pacote Promocional',       'Receber conteúdo e materiais',             'Conteúdo',                   3,  2),
  ('Pacote Promocional',       'Identidade visual (logo, cores, fontes)',  'Layout',                     7,  3),
  ('Pacote Promocional',       'Aprovação da identidade visual',           'Aprovação do cliente',       9,  4),
  ('Pacote Promocional',       'Registrar domínio e configurar hospedagem','Desenvolvimento',            10, 5),
  ('Pacote Promocional',       'Layout do site',                           'Layout',                     14, 6),
  ('Pacote Promocional',       'Aprovação do layout',                      'Aprovação do cliente',       16, 7),
  ('Pacote Promocional',       'Desenvolvimento',                          'Desenvolvimento',            22, 8),
  ('Pacote Promocional',       'Configurar Google Meu Negócio',            'Desenvolvimento',            24, 9),
  ('Pacote Promocional',       'Revisão e testes',                         'Revisão',                    26, 10),
  ('Pacote Promocional',       'Publicação e SSL',                         'Publicação',                 28, 11)
) as v(tipo, nome, cat, dias, ordem)
where not exists (select 1 from public.etapas_modelo where tipo_projeto = 'Pacote Promocional');

-- Conferência
select
  (select count(*) from public.tipos_projeto    where nome = 'Pacote Promocional')         as tipo_esperado_1,
  (select count(*) from public.modelos_contrato where tipo_projeto = 'Pacote Promocional') as modelo_esperado_1,
  (select count(*) from public.etapas_modelo    where tipo_projeto = 'Pacote Promocional') as etapas_esperado_11;
