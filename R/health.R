#' Estabelecimentos de saúde de Pernambuco (cadastro do CNES)
#'
#' Um estabelecimento por linha, na competência mais recente do Cadastro
#' Nacional de Estabelecimentos de Saúde (CNES, Ministério da Saúde):
#' endereço, tipo, natureza jurídica, atendimento pelo SUS, leitos,
#' equipamentos, serviços, equipes, vínculos e coordenada.
#'
#' Telefone e e-mail só vêm preenchidos nos estabelecimentos de órgãos
#' públicos. Nome de pessoa não é publicado: o consultório de pessoa física
#' vem sem `nome_fantasia` e sem `razao_social`, e a empresa individual vem
#' sem `razao_social`. Vale a partir da versão `2026-12-22_150632` dos dados.
#'
#' É a referência `"estabelecimentos_saude"` dos dados abertos, a mesma que
#' [condepe_reference()] lê, com os filtros mais comuns. Não exige o `sf`.
#'
#' @param code Código IBGE (7 dígitos) de um ou mais municípios. `NULL` traz
#'   todos.
#' @param hospitals Se `TRUE`, deixa só hospital geral, hospital
#'   especializado e hospital/dia (coluna `hospital`).
#' @param active Se `TRUE` (padrão), deixa só os estabelecimentos ativos;
#'   `FALSE` inclui os desativados.
#' @param refresh Se `TRUE`, ignora o cache e consulta o servidor.
#' @returns Um tibble com as colunas publicadas, descritas no catálogo dos
#'   dados abertos, com `attr(x, "version")` igual à versão do catálogo;
#'   `NULL`, com aviso, se a tabela não puder ser obtida. `latitude` e
#'   `longitude` só devem ir para mapa quando
#'   `situacao_coordenada == "confere"`.
#' @note Desde a 0.1.3. A versão 0.1.0 do CRAN não tem esta função: instale a do
#'   GitHub, `pak::pak("StrategicProjects/condepe-r")`.
#' @examplesIf interactive()
#' condepe_health_facilities(hospitals = TRUE)
#' condepe_health_facilities(code = "2611606", active = FALSE)
#' @export
condepe_health_facilities <- function(code = NULL, hospitals = FALSE, active = TRUE,
                                      refresh = FALSE) {
  code <- condepe_check_code(code)
  condepe_check_flag(hospitals)
  condepe_check_flag(active)
  condepe_check_flag(refresh)
  cat <- condepe_catalog_json(refresh = refresh)
  if (is.null(cat)) {
    return(NULL)
  }
  ids <- vapply(cat$referencias, function(r) as.character(condepe_or_na(r$id)), character(1))
  if (!"estabelecimentos_saude" %in% ids) {
    cli::cli_abort(
      "A tabela de estabelecimentos de sa\u00fade n\u00e3o est\u00e1 na vers\u00e3o publicada dos dados.",
      class = "condepe_error_no_reference", call = NULL
    )
  }
  out <- condepe_reference("estabelecimentos_saude", refresh = refresh)
  if (is.null(out)) {
    return(NULL)
  }
  versao <- attr(out, "version")
  manter <- rep(TRUE, nrow(out))
  if (!is.null(code)) manter <- manter & out$cd_municipio_ibge %in% code
  if (hospitals) manter <- manter & as.logical(out$hospital)
  if (active) manter <- manter & as.logical(out$ativo)
  out <- out[manter, , drop = FALSE]
  attr(out, "version") <- versao
  if (!is.null(code) && nrow(out) == 0L) {
    cli::cli_warn(
      "Nenhum estabelecimento de sa\u00fade para o {.arg code} pedido com esses filtros.",
      class = "condepe_warning_empty"
    )
  }
  out
}
