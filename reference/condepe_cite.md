# Como citar os dados

Os números do Observatório são das fontes originais (IBGE, Ministério da
Saúde, INEP, ...); a Condepe/Fidem os coleta, padroniza e organiza. A
citação põe a fonte original primeiro e o Observatório como organizador,
com a versão do catálogo.

## Usage

``` r
condepe_cite(x = NULL, version = NULL)
```

## Arguments

- x:

  Um data frame do pacote, identificadores de fonte ou nada.

- version:

  Versão (ou versões) do catálogo a citar quando `x` é um data frame.
  `NULL` (padrão) usa `attr(x, "version")`.

## Value

Um vetor de texto (classe `condepe_citation`, impresso uma citação por
parágrafo), uma citação por fonte com o `id_fonte` como nome, ou a
citação do acervo.
[`as.character()`](https://rdrr.io/r/base/character.html),
[`paste()`](https://rdrr.io/r/base/paste.html) e
[`writeLines()`](https://rdrr.io/r/base/writeLines.html) usam o texto
puro. `NULL`, com aviso, se for preciso o catálogo e o Observatório não
responder.

## Details

`x` pode ser:

- um resultado de
  [`condepe_data()`](https://strategicprojects.github.io/condepe-r/reference/condepe_data.md)
  ou
  [`condepe_series()`](https://strategicprojects.github.io/condepe-r/reference/condepe_series.md)
  — também depois de [`filter()`](https://rdrr.io/r/stats/filter.html),
  `mutate()` ou `bind_rows()`: a citação é montada a partir das colunas
  `id_fonte` e `fonte_original`, uma por fonte presente;

- um ou mais identificadores de fonte (`"sidra_pib_municipal"`),
  procurados no catálogo;

- nada: a citação do acervo inteiro.

## Versão citada

Num data frame, a versão é a de `attr(x, "version")`, gravada por
[`condepe_data()`](https://strategicprojects.github.io/condepe-r/reference/condepe_data.md)
e
[`condepe_series()`](https://strategicprojects.github.io/condepe-r/reference/condepe_series.md).
A função **não** supõe que dados sem esse atributo sejam da versão
corrente do catálogo: se o atributo se perdeu (ao gravar em CSV e ler de
novo, por exemplo), a citação sai com "versão não registrada", com um
aviso, a menos que você informe `version`.

O atributo também não acompanha a junção de tabelas:
[`rbind()`](https://rdrr.io/r/base/cbind.html) e `dplyr::bind_rows()`
ficam só com o da primeira. Ao juntar dados baixados em versões
diferentes, passe todas em `version`
(`version = c("2026-11-21_...", "2026-11-28_...")`).

## Examples

``` r
if (FALSE) { # interactive()
condepe_data("sidra_populacao_estimada") |> condepe_cite()
condepe_cite("datasus_sinasc")
condepe_cite()
}
```
