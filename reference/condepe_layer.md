# Camadas geográficas publicadas pelo Observatório

Lê qualquer tabela de referência com geometria publicada nos dados
abertos (`referencia/<id>.parquet`, GeoParquet listado no catálogo) como
objeto `sf`: além das que têm função própria
([`condepe_roads()`](https://strategicprojects.github.io/condepe-r/reference/condepe_roads.md),
[`condepe_hydrography()`](https://strategicprojects.github.io/condepe-r/reference/condepe_hydrography.md)),
as camadas territoriais, como `"terras_indigenas"` (FUNAI) e `"up_perh"`
(Unidades de Planejamento do PERH, APAC). A lista corrente, com a
indicação de quais têm geometria, está em
[`condepe_references()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md);
as tabelas sem geometria são lidas com
[`condepe_reference()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md).

## Usage

``` r
condepe_layer(id, refresh = FALSE)
```

## Arguments

- id:

  Identificador da camada no catálogo (ex.: `"terras_indigenas"`), um
  só.

- refresh:

  Se `TRUE`, baixa a camada de novo mesmo que haja cópia conferida em
  cache.

## Value

Um `sf` com as colunas publicadas e a geometria, com
`attr(x, "version")` igual à versão do catálogo; `NULL`, com aviso, se a
camada não existir no catálogo ou não puder ser obtida. Referência que
existe mas não tem geometria dá erro, antes de qualquer download.

## Note

Desde a 0.1.1. A versão 0.1.0 do CRAN não tem esta função: instale a do
GitHub, `pak::pak("StrategicProjects/condepe-r")`.

## Examples

``` r
if (FALSE) { # interactive()
tis <- condepe_layer("terras_indigenas")
tis[, c("nome", "etnia", "fase", "area_ha")]
}
```
