# condepe (development version)

* **Dados que mudaram** (a partir da versão `2026-12-22_150632`): no cadastro
  de estabelecimentos de saúde (`condepe_health_facilities()` e a referência
  `estabelecimentos_saude`), `telefone` e `email` só vêm preenchidos nos
  estabelecimentos de órgãos públicos; antes vinham em toda pessoa jurídica.
  O consultório de pessoa física vem sem `nome_fantasia` e sem
  `razao_social`, e a empresa individual vem sem `razao_social`: são nomes
  de pessoas. As colunas continuam as mesmas. Quem guardou uma versão
  anterior do cadastro deve baixá-la de novo (`refresh = TRUE`) e apagar a
  cópia antiga.

# condepe 0.1.4

* **`condepe_add_labels()`**: acrescenta a uma tabela de `condepe_data()`,
  `condepe_series()` ou `condepe_indicators()` o nome de exibição de cada
  indicador, o mesmo do portal do Observatório, e as colunas `codigo`,
  `medida`, `assunto_indicador`, `grupo` e `chave_serie`. Serve para as
  fontes em que o `indicador_base` é um código da origem (indicadores do
  INEP, contas do Siconfi e do TCE-PE, quesitos da MUNIC). O
  `indicador_base` não muda.
* **Valores que mudaram nos dados** (a partir da versão
  `2026-12-07_201118`): em `siope_indicadores`, o valor de cada ano fechado
  passou a ser o do 6º bimestre, que é o resultado do exercício, e o do ano
  corrente, o do último bimestre que o município entregou. Antes eram
  publicados o 1º e o 2º bimestres. Quem baixou a série antes dessa versão
  vai encontrar números diferentes.
* **Fonte e séries novas** (versão `2026-12-07_233951`):
  `sidra_censo_2022_quilombolas` (população quilombola do Censo 2022), preço
  médio do leite pago ao produtor em `sidra_leite`, óbitos por local de
  ocorrência em `sidra_registro_civil_obitos`, total anual em
  `porto_suape_carga` e a área do município coberta por unidades de
  conservação em `mma_cnuc`.

# condepe 0.1.3

* **`condepe_health_facilities()`**: os estabelecimentos de saúde de
  Pernambuco, um por linha, na competência mais recente do Cadastro Nacional
  de Estabelecimentos de Saúde (CNES): endereço, tipo, natureza jurídica,
  atendimento pelo SUS, leitos, equipamentos, serviços, equipes, vínculos e
  coordenada. Filtra por município (`code`), só hospitais
  (`hospitals = TRUE`) e inclui os desativados com `active = FALSE`. Não
  exige o `sf`.
* **Nomes de série que mudaram nos dados** (a partir da versão
  `2026-12-04_001343`):
  * `datasus_leitos` deixou de publicar cinco séries que repetiam outras com
    o mesmo número: "Leitos hospitalares - Cirúrgicos", "- Clínicos",
    "- Obstétricos", "- Pediátricos" e "Leitos complementares (UTI, UCI, UCO
    e intermediários)". Use "Leitos existentes - Cirúrgico", "- Clínico",
    "- Obstétrico", "- Pediátrico" e "- Complementar".
  * `datasus_internacoes`: as séries mensais, pelo município do
    estabelecimento, ganharam "(local de internação)" no nome, e as anuais,
    pelo município do paciente, ganharam "(residência)". Por exemplo,
    "Internações hospitalares do SUS - Total" passou a
    "Internações hospitalares do SUS (residência) - Total".

# condepe 0.1.2

Correções de robustez pedidas nas issues #1 a #6.

* **Cache (#1).** A limpeza automática das versões antigas apagava toda
  subpasta da pasta de cache, inclusive as que não eram do pacote, quando
  `condepe.cache_dir` apontava para uma pasta com outros conteúdos. Agora o
  pacote registra o que cria em `.condepe-cache` e só apaga o que está nesse
  registro, na limpeza automática e em `condepe_cache_clear()`, que numa
  pasta sem o registro avisa e não apaga nada. O cache de versões anteriores
  do pacote é reaproveitado sem novo download.
* `catalogo.json` truncado no cache deixa de derrubar `condepe_catalog()`: é
  descartado e baixado de novo. Catálogo, manifesto e arquivos são gravados
  num temporário de nome único e só então trocados pelo destino.
* Os caminhos que vêm do catálogo e do manifesto (`versao`, `caminho`,
  `edicao`, `arquivo`) são conferidos antes de qualquer escrita: `..`,
  caminho absoluto, barra invertida ou letra de unidade dão
  `condepe_error_integrity`.
* **`condepe_series()` (#2)** confere os argumentos antes de baixar: `code`
  com 6 dígitos, nome ou `NA`, `years` fracionário e `indicator` vazio dão
  erro, em vez de zero linhas. Filtro válido sem observação passa a dar aviso
  (classe `condepe_warning_empty`), visível também em scripts.
  `condepe_layer()` exige um identificador só, não vazio.
* **`condepe_cite()` (#3)** não supõe mais a versão corrente do catálogo para
  dados sem `attr(x, "version")`: cita "versão não registrada", com aviso, e
  ganha o argumento `version`, que aceita mais de uma versão (dados juntados
  de publicações diferentes). `NA` em `id_fonte` ou `fonte_original` dá erro;
  `character(0)` devolve vazio sem consultar o catálogo.
* **Referências (#4).** `condepe_references()` lista as tabelas de referência
  publicadas, com a indicação de quais têm geometria, e `condepe_reference()`
  lê qualquer uma como tibble (`"cbo2002"`, `"rais_subsetor_ibge"`,
  `"rais_tamanho_estabelecimento"`…). `condepe_layer()` recusa, antes do
  download, uma referência sem geometria.
* **Malha sem rede (#6).** `condepe_geometry()` guarda o manifesto da malha
  no cache (6 horas, como o catálogo) e, sem rede, usa a edição que já está em
  disco; antes devolvia `NULL` mesmo com a malha conferida em cache. A malha
  do IBGE só entra no cache se a resposta trouxer os 185 municípios.
* **Documentação (#5).** `up_perh` em `level` de `condepe_geometry()`; o
  código `"2600000"` de `bcb_conjuntura` (Brasil como referência nacional)
  explicado em `condepe_series()` e `condepe_localities()`; nota sobre os
  polígonos da malha e o s2. `condepe_geometry(level, refresh = TRUE)` passa a
  atualizar também a tabela de regiões.

Depois de uma revisão de código da própria 0.1.2, antes de qualquer release:

* O registro do cache ficou mais estrito. Uma pasta que já existia com nome de
  versão ou `malha` não passa a ser do pacote (ele a usa, mas nunca a apaga);
  na pasta padrão só são adotados o catálogo, a malha e as pastas com nome de
  versão. Os itens são apagados pelo nome literal (`unlink()` expande curingas,
  e um `*` no registro apagava a pasta inteira), e nomes com `*`, `?` ou `[`
  são recusados. O que não pôde ser apagado continua registrado e é avisado.
* A limpeza automática só apaga versões **anteriores** à corrente: uma sessão
  ainda no catálogo antigo não apaga a versão nova que outra acabou de baixar.
* Um link dentro do cache apontando para fora é recusado
  (`condepe_error_integrity`). A escrita não tem mais o recurso de copiar por
  cima do destino, que deixava o arquivo pela metade para quem o lesse.
* Catálogo e manifesto com estrutura inválida (`fontes` que não são objetos,
  manifesto sem a edição em GeoJSON) são recusados e não substituem a cópia
  válida do cache.
* Um arquivo que saiu de `atual/` numa publicação posterior é lido da árvore
  imutável da versão, em vez de dar "sem rede".
* O manifesto novo da malha só substitui o do cache depois de a malha da
  edição nova estar baixada e conferida; se ela não baixa, vale a anterior.
* `condepe_add_geometry()` preserva `version` e `citation` dos dados (a edição
  da malha vai em `geometry_version`): antes, `condepe_cite()` do resultado
  citava a edição da malha como versão dos dados.
* `code = 2611606.1` deixa de ser lido como 2611606, e `years = Inf` dá erro.
* A malha do IBGE é conferida contra os 185 códigos da tabela embutida e
  precisa ter geometria; um arquivo truncado no cache é baixado de novo.
* Referência sem a lista de colunas no catálogo volta a ser lida por
  `condepe_layer()` (o arquivo decide se há geometria); referência sem Parquet
  avisa em vez de devolver `NULL` em silêncio.
* `refresh`, `offline`, `noronha` e `all` precisam ser `TRUE` ou `FALSE`.

# condepe 0.1.1

* `condepe_geometry()` passa a ler a edição padronizada da Malha Municipal
  (`2025-v4`, campo `corrente` do manifesto), com as colunas já nos nomes do
  Observatório. O resultado é o mesmo de antes: 185 feições, as mesmas
  colunas e a mesma geometria. Manifesto sem `corrente` segue funcionando.
* `condepe_regions()`: seis colunas novas com os códigos oficiais das regiões
  (`cd_mesorregiao`, `cd_microrregiao`, `cd_regiao_intermediaria`,
  `cd_regiao_imediata`, do IBGE; `cd_regiao_saude` e `cd_macrorregiao_saude`,
  do DATASUS), no fim da tabela.
* Goiana deixa a Região Metropolitana do Recife, que passa a ter 14
  municípios (Lei Complementar Estadual nº 426/2020).
* Regiões imediatas "Goiana - Timbaúba" e "Belo Jardim - Pesqueira" sem o
  "¿" que a API do IBGE devolve no lugar do travessão.

* `condepe_roads()`: a malha rodoviária de Pernambuco (DER-PE, SRE 2026-2027,
  com os trechos federais do SNV/DNIT) como `sf` de linhas, lida do GeoParquet
  `referencia/rodovias.parquet` publicado pelo Observatório, com filtro por
  tipo (estaduais, federais, vicinais, acessos).
* `condepe_hydrography()`: hidrografia de Pernambuco recortada da ANA — rios
  (BHO nível 5), rios principais, massas d'água, reservatórios acompanhados
  (com capacidade e demandas) e Unidades de Planejamento Hídrico — como `sf`.
* `condepe_layer(id)`: qualquer camada geográfica publicada no catálogo
  (`terras_indigenas`, `up_perh`…) como `sf`.
* `condepe_regions()` e `condepe_geometry()` ganham a regionalização `up_perh`
  (Unidades de Planejamento do PERH, APAC): doze regionalizações.
* Catálogo guardado (até 6 h) e versão nova publicada nesse intervalo: o
  arquivo em `atual/` já não batia com o SHA-256 do catálogo e a chamada
  falhava com `condepe_error_integrity`. Agora o cliente lê a árvore imutável
  da própria versão (`<versão>/…` no canônico, tag no espelho) antes de
  desistir.
* Vignette de mapas com a seção "Camadas geográficas" (rodovias, hidrografia e
  terras indígenas sobre a malha).

# condepe 0.1.0

* Primeira submissão ao CRAN: `condepe_catalog()`, `condepe_indicators()`, `condepe_data()`,
  `condepe_series()` e `condepe_localities()`, que leem os dados abertos do
  Observatório (endereço canônico, espelho no Hugging Face como reserva) com
  cache em disco por versão do catálogo e conferência por SHA-256.
* Mapas: `condepe_geometry()` (Malha Municipal de Pernambuco da Condepe/Fidem,
  conferida pelo SHA-256 do manifesto, ou a malha do IBGE), dissolvida em
  regiões com `level`; `condepe_regions()` com onze regionalizações (Regiões
  de Desenvolvimento, meso e microrregiões, regiões imediatas e
  intermediárias, regiões e macrorregiões de saúde, GRE, regiões fiscais, DRO do DER,
  regiões metropolitanas), lida da tabela publicada pelo Observatório
  (`referencia/regioes.parquet`, com cache e SHA-256) ou da cópia embutida,
  sem rede ou com `offline = TRUE`; `condepe_add_geometry()` junta os dados à malha. Quatro guias:
  primeiros passos, exemplos, mapas e a relação das fontes.
* `condepe_cite()`: a citação com a fonte original primeiro e o Observatório
  como organizador — de um resultado (também depois de `filter()` ou
  `bind_rows()`), de identificadores de fonte ou do acervo.
