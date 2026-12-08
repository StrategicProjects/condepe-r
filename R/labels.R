#' Nome de exibição dos indicadores
#'
#' Acrescenta a uma tabela de [condepe_data()], [condepe_series()] ou
#' [condepe_indicators()] o nome por extenso de cada indicador, como aparece
#' no portal do Observatório, e as colunas que o descrevem. Em várias fontes
#' o `indicador_base` é um código da origem (conta contábil, quesito, coluna
#' de planilha do INEP); o nome de exibição diz o que ele é.
#'
#' Os nomes vêm da referência `"indicadores"` dos dados abertos, a mesma que
#' [condepe_reference()] lê, ligada por `id_fonte` e `indicador_base`. O
#' `indicador_base` não muda: continua sendo a chave da série.
#'
#' @param data Tabela com a coluna `indicador_base`.
#' @param source Identificador da fonte. Só é preciso quando `data` não tem a
#'   coluna `id_fonte`, como a saída de [condepe_indicators()].
#' @param refresh Se `TRUE`, ignora o cache e consulta o servidor.
#' @returns `data` com as colunas `nome` (nome de exibição; igual ao
#'   `indicador_base` nas fontes sem regra própria), `codigo` (código do item
#'   na origem), `medida` (o que se mede, sem os recortes),
#'   `assunto_indicador` (sobre o que se mede), `grupo` (quadro de origem) e
#'   `chave_serie` (igual nas séries que o portal mostra juntas). Indicador
#'   que não está na referência fica com `nome` igual ao `indicador_base`. Se
#'   a referência não puder ser obtida, devolve `data` sem mudança, com aviso.
#' @note Desde a 0.1.4. A versão 0.1.0 do CRAN não tem esta função: instale a do
#'   GitHub, `pak::pak("StrategicProjects/condepe-r")`.
#' @examplesIf interactive()
#' condepe_add_labels(condepe_indicators("inep_esforco_docente"),
#'   source = "inep_esforco_docente"
#' )
#' @export
condepe_add_labels <- function(data, source = NULL, refresh = FALSE) {
  condepe_check_flag(refresh)
  if (!is.data.frame(data) || !"indicador_base" %in% names(data)) {
    cli::cli_abort("{.arg data} must be a data frame with the column {.field indicador_base}.", call = NULL)
  }
  if (is.null(source)) {
    if (!"id_fonte" %in% names(data)) {
      cli::cli_abort(
        "{.arg data} has no {.field id_fonte} column: pass the source id in {.arg source}.",
        call = NULL
      )
    }
    fonte <- as.character(data$id_fonte)
  } else {
    condepe_check_id(source, "source")
    fonte <- rep(source, nrow(data))
  }
  novas <- c("nome", "codigo", "medida", "assunto_indicador", "grupo", "chave_serie")
  repetidas <- intersect(novas, names(data))
  if (length(repetidas) > 0L) {
    cli::cli_abort("{.arg data} already has {.field {repetidas}}: labels were added before.", call = NULL)
  }
  ref <- condepe_reference("indicadores", refresh = refresh)
  if (is.null(ref)) {
    cli::cli_warn(
      "The {.val indicadores} reference could not be read; returning {.arg data} without the labels.",
      class = "condepe_warning_format"
    )
    return(data)
  }
  linha <- match(paste(fonte, data$indicador_base), paste(ref$id_fonte, ref$indicador_base))
  coluna <- function(nome) {
    if (nome %in% names(ref)) as.character(ref[[nome]])[linha] else rep(NA_character_, nrow(data))
  }
  out <- data
  out$nome <- coluna("nome")
  sem <- is.na(out$nome)
  out$nome[sem] <- as.character(data$indicador_base)[sem]
  out$codigo <- coluna("codigo")
  out$medida <- coluna("medida")
  out$assunto_indicador <- coluna("assunto")
  out$grupo <- coluna("grupo")
  out$chave_serie <- coluna("chave_serie")
  for (a in c("version", "citation")) attr(out, a) <- attr(data, a)
  out
}
