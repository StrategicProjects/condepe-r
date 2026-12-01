# Série de um ou mais indicadores

Filtra uma fonte por indicador e, se pedido, por localidade e ano.

## Usage

``` r
condepe_series(source, indicator, code = NULL, years = NULL, refresh = FALSE)
```

## Arguments

- source:

  Identificador da fonte, por exemplo `"sidra_populacao_estimada"` (veja
  [`condepe_catalog()`](https://strategicprojects.github.io/condepe-r/reference/condepe_catalog.md)).

- indicator:

  Um ou mais valores de `indicador_base`, exatamente como listados por
  [`condepe_indicators()`](https://strategicprojects.github.io/condepe-r/reference/condepe_indicators.md).

- code:

  Códigos IBGE: 7 dígitos para municípios, `"26"` para o Estado. `NULL`
  mantém todas as localidades. Veja "Códigos especiais".

- years:

  Anos a manter, em números inteiros; `NULL` mantém todos.

- refresh:

  Se `TRUE`, baixa de novo mesmo que haja cópia conferida em cache.

## Value

Um tibble no formato longo de
[`condepe_data()`](https://strategicprojects.github.io/condepe-r/reference/condepe_data.md),
ordenado por localidade, ano e mês. Filtro válido que não encontra
observação devolve zero linhas com um aviso (classe
`condepe_warning_empty`); argumento malformado (código com 6 dígitos,
ano fracionário, indicador vazio) dá erro.

## Códigos especiais

Além dos 185 códigos de município (7 dígitos) e de `"26"` (Pernambuco),
a coluna `cd_municipio_ibge` traz, em `bcb_conjuntura`, o código
`"2600000"`: não é um município, é o **Brasil** como indicador nacional
de referência (IPCA, Selic, câmbio, IBC-Br). Quem seleciona as linhas de
Pernambuco com `startsWith(cd_municipio_ibge, "26")` leva essas linhas
junto; para o Estado use `code = "26"` e, para os municípios, os códigos
de
[`condepe_localities()`](https://strategicprojects.github.io/condepe-r/reference/condepe_localities.md).

## Examples

``` r
if (FALSE) { # interactive()
# População do Recife (IBGE 2611606) desde 2020
condepe_series(
  "sidra_populacao_estimada", "Populacao residente estimada",
  code = "2611606", years = 2020:2026
)
}
```
