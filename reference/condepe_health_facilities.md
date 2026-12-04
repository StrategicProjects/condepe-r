# Estabelecimentos de saúde de Pernambuco (cadastro do CNES)

Um estabelecimento por linha, na competência mais recente do Cadastro
Nacional de Estabelecimentos de Saúde (CNES, Ministério da Saúde):
endereço, tipo, natureza jurídica, atendimento pelo SUS, leitos,
equipamentos, serviços, equipes, vínculos e coordenada. Telefone e
e-mail só existem para pessoa jurídica.

## Usage

``` r
condepe_health_facilities(
  code = NULL,
  hospitals = FALSE,
  active = TRUE,
  refresh = FALSE
)
```

## Arguments

- code:

  Código IBGE (7 dígitos) de um ou mais municípios. `NULL` traz todos.

- hospitals:

  Se `TRUE`, deixa só hospital geral, hospital especializado e
  hospital/dia (coluna `hospital`).

- active:

  Se `TRUE` (padrão), deixa só os estabelecimentos ativos; `FALSE`
  inclui os desativados.

- refresh:

  Se `TRUE`, ignora o cache e consulta o servidor.

## Value

Um tibble com as colunas publicadas, descritas no catálogo dos dados
abertos, com `attr(x, "version")` igual à versão do catálogo; `NULL`,
com aviso, se a tabela não puder ser obtida. `latitude` e `longitude` só
devem ir para mapa quando `situacao_coordenada == "confere"`.

## Details

É a referência `"estabelecimentos_saude"` dos dados abertos, a mesma que
[`condepe_reference()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md)
lê, com os filtros mais comuns. Não exige o `sf`.

## Note

Desde a 0.1.3. A versão 0.1.0 do CRAN não tem esta função: instale a do
GitHub, `pak::pak("StrategicProjects/condepe-r")`.

## Examples

``` r
if (FALSE) { # interactive()
condepe_health_facilities(hospitals = TRUE)
condepe_health_facilities(code = "2611606", active = FALSE)
}
```
