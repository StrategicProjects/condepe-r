# Municípios de Pernambuco e o Estado, com código IBGE

Tirados da fonte de estimativas de população, que cobre os 185
municípios (Fernando de Noronha incluído); o Estado (`"26"`) vem
primeiro.

## Usage

``` r
condepe_localities(refresh = FALSE)
```

## Arguments

- refresh:

  Se `TRUE`, baixa de novo mesmo que haja cópia conferida em cache.

## Value

Um tibble com `cd_municipio_ibge` e `nm_municipio`.

## Details

São estes os códigos de localidade de Pernambuco. O código `"2600000"`,
que aparece só em `bcb_conjuntura`, não está aqui de propósito: é o
Brasil como indicador nacional de referência (veja
[`condepe_series()`](https://strategicprojects.github.io/condepe-r/reference/condepe_series.md)).

## Examples

``` r
if (FALSE) { # interactive()
condepe_localities()
}
```
