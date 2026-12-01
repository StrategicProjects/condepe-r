# Tabelas de referência publicadas pelo Observatório

`condepe_references()` lista as tabelas de referência dos dados abertos:
as camadas geográficas (rodovias, hidrografia, terras indígenas, ...) e
as tabelas de apoio sem geometria, como a Classificação Brasileira de
Ocupações (`"cbo2002"`) e os dicionários dos cubos da RAIS.
`condepe_reference()` lê uma delas como tibble.

## Usage

``` r
condepe_references(refresh = FALSE)

condepe_reference(id, refresh = FALSE)
```

## Arguments

- refresh:

  Se `TRUE`, ignora o cache e consulta o servidor.

- id:

  Identificador da referência, como em `condepe_references()$id`.

## Value

`condepe_references()`: um tibble com `id`, `descricao`,
`fonte_original`, `linhas`, `unidade`, `geometria` (se há geometria;
`NA` quando o catálogo não descreve as colunas da referência) e
`formatos` (os formatos publicados, separados por vírgula). Zero linhas,
com aviso, se o Observatório não responder.

`condepe_reference()`: um tibble com as colunas publicadas, com
`attr(x, "version")` igual à versão do catálogo; `NULL`, com aviso, se a
referência não puder ser obtida.

## Details

Para as camadas com geometria,
[`condepe_layer()`](https://strategicprojects.github.io/condepe-r/reference/condepe_layer.md)
devolve um objeto `sf`; `condepe_reference()` devolve só os atributos,
sem a coluna de geometria.

## Note

Desde a 0.1.2. A versão 0.1.0 do CRAN não tem esta função: instale a do
GitHub, `pak::pak("StrategicProjects/condepe-r")`.

## Examples

``` r
if (FALSE) { # interactive()
condepe_references()
condepe_reference("cbo2002")
}
```
