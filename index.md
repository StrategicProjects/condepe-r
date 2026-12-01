# condepe

Acesso, pelo R, aos dados abertos do **Observatório de Pernambuco**,
publicados pela [Condepe/Fidem](https://cf.pe.gov.br) (Agência Estadual
de Planejamento e Pesquisas de Pernambuco): séries municipais de
população, economia, finanças públicas, trabalho, educação, saúde,
segurança, transporte e meio ambiente para os 185 municípios de
Pernambuco.

Todas as fontes são publicadas no mesmo formato longo (uma observação
por linha, 15 colunas), e por isso um único conjunto de funções atende a
todas, devolvendo tibbles.

## Instalação

Por enquanto, prefira a versão do GitHub:

``` r

# install.packages("pak")
pak::pak("StrategicProjects/condepe-r")
```

> **A versão do CRAN está atrás.** `install.packages("condepe")` instala
> a 0.1.0, que não tem todas as funções deste site nem as correções mais
> recentes. Faltam nela
> [`condepe_roads()`](https://strategicprojects.github.io/condepe-r/reference/condepe_roads.md),
> [`condepe_hydrography()`](https://strategicprojects.github.io/condepe-r/reference/condepe_hydrography.md),
> [`condepe_layer()`](https://strategicprojects.github.io/condepe-r/reference/condepe_layer.md),
> [`condepe_references()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md)
> e
> [`condepe_reference()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md),
> além da regionalização `up_perh`, e ela tem um defeito no cache quando
> a pasta de cache é trocada para uma pasta com outros conteúdos.
> Confira a sua versão com `packageVersion("condepe")`: este site
> descreve a 0.1.2. Detalhes em
> [Novidades](https://strategicprojects.github.io/condepe-r/news/index.md).

## Uso

``` r

library(condepe)

# Fontes disponíveis (uma por linha) e a versão do catálogo
cat <- condepe_catalog()
attr(cat, "version")

# Indicadores de uma fonte
condepe_indicators("sidra_populacao_estimada")

# Uma série: Recife (IBGE 2611606), de 2020 em diante
condepe_series(
  "sidra_populacao_estimada", "Populacao residente estimada",
  code = "2611606", years = 2020:2026
)

# Uma fonte inteira e a lista de municípios
condepe_data("datasus_sinasc")
condepe_localities()

# Mapas (requer o pacote sf): malha da Condepe/Fidem ou do IBGE,
# regionalizações do estado e junção dos dados pelo código IBGE
malha <- condepe_geometry(noronha = FALSE)
rd <- condepe_geometry("rd")            # Regiões de Desenvolvimento
condepe_regions("regiao_saude")         # a que região pertence cada município
mapa <- condepe_add_geometry(condepe_series(
  "sidra_populacao_estimada", "Populacao residente estimada", years = 2025
))
```

Os nomes das colunas ficam em português, como publicados, para que todo
resultado possa ser rastreado até os arquivos oficiais:
`cd_municipio_ibge`, `nm_municipio`, `ano`, `mes`, `indicador`,
`indicador_base`, `valor`, `unidade`, `natureza`, `id_fonte`, `eixo`,
`tema`, `assunto`, `fonte_original`, `arquivo_origem`. Séries mensais
trazem o período em `indicador` (`"... [MM/AAAA]"`) e em `mes`;
`indicador_base` é o rótulo sem ele.

Guias: [primeiros
passos](https://strategicprojects.github.io/condepe-r/articles/condepe.md),
[exemplos](https://strategicprojects.github.io/condepe-r/articles/exemplos.md),
[mapas](https://strategicprojects.github.io/condepe-r/articles/mapas.md)
e a [relação das
fontes](https://strategicprojects.github.io/condepe-r/articles/fontes.md).

## Fontes do Observatório

Versão **`2026-11-05_235518`** do catálogo: **75 fontes**, **113.497
indicadores** e **8.890.619 observações**. O identificador da fonte é o
que se passa às funções do pacote; clique num eixo para abrir a lista. A
relação também está no guia [Fontes do
Observatório](https://strategicprojects.github.io/condepe-r/articles/fontes.md).

Economia 26 fontes · 89.374 indicadores

[TABLE]

Infraestrutura 2 fontes · 29 indicadores

[TABLE]

Social 44 fontes · 15.060 indicadores

[TABLE]

Território 3 fontes · 9.034 indicadores

[TABLE]

## De onde vêm os dados

- **Canônico:** <https://cf.pe.gov.br/observatorio/dados/atual/>
- **Espelho (reserva):** o dataset do Hugging Face
  [`mlkwy/observatorio-pernambuco`](https://huggingface.co/datasets/mlkwy/observatorio-pernambuco),
  com os mesmos caminhos.

Os arquivos ficam em cache em disco por versão do catálogo
([`condepe_cache_dir()`](https://strategicprojects.github.io/condepe-r/reference/condepe_cache_dir.md))
e são conferidos pelo SHA-256 publicado no catálogo; o catálogo vale por
6 horas. Se nenhum dos dois endereços responder, as funções avisam e
devolvem um tibble vazio com as colunas documentadas. As opções estão em
[`?condepe`](https://strategicprojects.github.io/condepe-r/reference/condepe-package.md).

## Fontes, citação e licença

Os números **não são produzidos pela Condepe/Fidem**: cada série vem de
uma fonte pública oficial (IBGE, Ministério da Saúde, INEP, Ministério
do Trabalho, Tesouro Nacional, TCE-PE, Banco Central, entre outras),
indicada em toda linha pelas colunas `fonte_original` e
`arquivo_origem`. A Condepe/Fidem coleta, confere, padroniza e organiza
essas séries no Observatório de Pernambuco.

Ao usar os dados, cite **a fonte original** e o Observatório como
organizador, com a versão do catálogo.
[`condepe_cite()`](https://strategicprojects.github.io/condepe-r/reference/condepe_cite.md)
monta a citação:

``` r

condepe_data("sidra_populacao_estimada") |> condepe_cite()  # uma por fonte presente
condepe_cite("datasus_sinasc")                               # pelo identificador
condepe_cite()                                               # o acervo inteiro
```

Funciona também depois de
[`filter()`](https://rdrr.io/r/stats/filter.html) ou `bind_rows()`,
porque usa as colunas `id_fonte` e `fonte_original`. Por exemplo:

> IBGE - Estimativas da Populacao. Dados organizados pela Condepe/Fidem
> no Observatório de Pernambuco (fonte `sidra_populacao_estimada`),
> versão 2026-11-05_235518,
> <https://cf.pe.gov.br/observatorio/fontes/sidra_populacao_estimada>.

A organização (padronização, estrutura, catálogo e metadados) é
publicada sob [CC BY
4.0](https://creativecommons.org/licenses/by/4.0/deed.pt-br); os dados
de cada fonte seguem os termos de uso de quem os publicou.

Código: MIT. Para ler ou gravar buckets *privados* do `s3.pe.gov.br` com
chave de acesso, veja o
[`s3pe`](https://github.com/StrategicProjects/s3pe); o `condepe` não
precisa de chave, porque os dados abertos do Observatório são públicos.
Há um pacote Python com as mesmas funções: [`condepe` para
Python](https://github.com/StrategicProjects/condepe-py).
