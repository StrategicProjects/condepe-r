# condepe: Access the Open Data of the Pernambuco Observatory

A tidy interface to the open data of the Observatory of Pernambuco,
Brazil (<https://cf.pe.gov.br/observatorio>): municipal series on
population, economy, public finance, labour, education, health,
security, transport and environment, collected from official public
sources (such as the Brazilian Institute of Geography and Statistics and
the Ministry of Health, identified in every row) and organised by
'Condepe/Fidem', the State Agency for Planning and Research, every
source in the same long format, returned as tibbles. Also provides the
municipal boundaries and twelve official regional classifications of the
municipalities, ready for maps, and citations that credit the original
source. Files are read from the canonical endpoint with a 'Hugging Face'
mirror as fallback, cached on disk per catalogue version and checked
against their published 'SHA-256'. Network failures are handled
gracefully.

## Versão do CRAN e versão do GitHub

A versão do CRAN pode estar atrás da versão em desenvolvimento, que fica
em <https://github.com/StrategicProjects/condepe-r>. A 0.1.0 do CRAN não
tem
[`condepe_roads()`](https://strategicprojects.github.io/condepe-r/reference/condepe_roads.md),
[`condepe_hydrography()`](https://strategicprojects.github.io/condepe-r/reference/condepe_hydrography.md),
[`condepe_layer()`](https://strategicprojects.github.io/condepe-r/reference/condepe_layer.md),
[`condepe_references()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md)
nem
[`condepe_reference()`](https://strategicprojects.github.io/condepe-r/reference/condepe_references.md),
nem a regionalização `up_perh`, e não traz as correções do cache da
0.1.2. Se uma função da documentação não existir na sua instalação,
confira `packageVersion("condepe")` e instale a do GitHub:
`pak::pak("StrategicProjects/condepe-r")`.

## Opções do pacote

- `condepe.quiet`: silencia as mensagens informativas. Padrão `TRUE` em
  sessões não interativas.

- `condepe.cache_dir`: local do cache. Padrão
  `tools::R_user_dir("condepe", "cache")` (ou `CONDEPE_CACHE_DIR`).

- `condepe.catalog_max_age`: segundos em que o catálogo em cache vale
  sem consultar o servidor. Padrão 6 horas.

- `condepe.base_url`, `condepe.mirror_url`: o endereço canônico e o
  espelho (também `CONDEPE_URL` / `CONDEPE_MIRROR_URL`); espelho vazio
  desliga o fallback.

- `condepe.max_tries`, `condepe.timeout`: tentativas (padrão 3, com
  espera exponencial) e tempo limite de cada requisição em segundos
  (padrão 60).

## See also

Useful links:

- <https://github.com/StrategicProjects/condepe-r>

- <https://strategicprojects.github.io/condepe-r/>

- <https://cf.pe.gov.br/observatorio>

- Report bugs at <https://github.com/StrategicProjects/condepe-r/issues>

## Author

**Maintainer**: André Leite <leite@castlab.org>
([ORCID](https://orcid.org/0000-0002-4718-9766))

Authors:

- André Leite <leite@castlab.org>
  ([ORCID](https://orcid.org/0000-0002-4718-9766))

- Marcos Wasiliew <marcos.wasiliew@gmail.com>
  ([ORCID](https://orcid.org/0009-0004-4694-3159))

- Hugo Vasconcelos <hugo.vasconcelos@ufpe.br>
  ([ORCID](https://orcid.org/0000-0001-6249-0920))

- Carlos Amorim <carlos.agaf@ufpe.br>
  ([ORCID](https://orcid.org/0000-0001-6315-8305))

- Diogo Bezerra <diogo.bezerra@ufpe.br>
  ([ORCID](https://orcid.org/0000-0002-1216-8674))

- Júlia Nascimento Barreto <juliabarreto@gd.seplag.pe.gov.br>
  ([ORCID](https://orcid.org/0009-0004-2851-7770))
