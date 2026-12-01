#' @keywords internal
#' @section Versão do CRAN e versão do GitHub:
#'
#' A versão do CRAN pode estar atrás da versão em desenvolvimento, que fica em
#' <https://github.com/StrategicProjects/condepe-r>. A 0.1.0 do CRAN não tem
#' [condepe_roads()], [condepe_hydrography()], [condepe_layer()],
#' [condepe_references()] nem [condepe_reference()], nem a regionalização
#' `up_perh`, e não traz as correções do cache da 0.1.2. Se uma função da
#' documentação não existir na sua instalação, confira
#' `packageVersion("condepe")` e instale a do GitHub:
#' `pak::pak("StrategicProjects/condepe-r")`.
#'
#' @section Opções do pacote:
#'
#' * `condepe.quiet`: silencia as mensagens informativas. Padrão `TRUE` em
#'   sessões não interativas.
#' * `condepe.cache_dir`: local do cache. Padrão
#'   `tools::R_user_dir("condepe", "cache")` (ou `CONDEPE_CACHE_DIR`).
#' * `condepe.catalog_max_age`: segundos em que o catálogo em cache vale sem
#'   consultar o servidor. Padrão 6 horas.
#' * `condepe.base_url`, `condepe.mirror_url`: o endereço canônico e o
#'   espelho (também `CONDEPE_URL` / `CONDEPE_MIRROR_URL`); espelho vazio
#'   desliga o fallback.
#' * `condepe.max_tries`, `condepe.timeout`: tentativas (padrão 3, com
#'   espera exponencial) e tempo limite de cada requisição em segundos
#'   (padrão 60).
"_PACKAGE"

## usethis namespace: start
## usethis namespace: end
NULL
