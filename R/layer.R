#' Camadas geográficas publicadas pelo Observatório
#'
#' Lê qualquer tabela de referência com geometria publicada nos dados abertos
#' (`referencia/<id>.parquet`, GeoParquet listado no catálogo) como objeto
#' `sf`: além das que têm função própria ([condepe_roads()],
#' [condepe_hydrography()]), as camadas territoriais, como
#' `"terras_indigenas"` (FUNAI) e `"up_perh"` (Unidades de Planejamento do
#' PERH, APAC). A lista corrente, com a indicação de quais têm geometria, está
#' em [condepe_references()]; as tabelas sem geometria são lidas com
#' [condepe_reference()].
#'
#' @param id Identificador da camada no catálogo (ex.: `"terras_indigenas"`),
#'   um só.
#' @param refresh Se `TRUE`, baixa a camada de novo mesmo que haja cópia
#'   conferida em cache.
#' @returns Um `sf` com as colunas publicadas e a geometria, com
#'   `attr(x, "version")` igual à versão do catálogo; `NULL`, com aviso, se a
#'   camada não existir no catálogo ou não puder ser obtida. Referência que
#'   existe mas não tem geometria dá erro, antes de qualquer download.
#' @note Desde a 0.1.1. A versão 0.1.0 do CRAN não tem esta função: instale a do
#'   GitHub, `pak::pak("StrategicProjects/condepe-r")`.
#' @examplesIf interactive()
#' tis <- condepe_layer("terras_indigenas")
#' tis[, c("nome", "etnia", "fase", "area_ha")]
#' @export
condepe_layer <- function(id, refresh = FALSE) {
  rlang::check_installed("sf", reason = "para ler as camadas geogr\u00e1ficas.")
  condepe_check_id(id)
  rotulo <- paste0("a camada ", cli::format_inline("{.val {id}}"))
  condepe_geo_reference(id, refresh = refresh, rotulo = rotulo)
}

#' Um identificador: um texto só, não vazio
#' @noRd
condepe_check_id <- function(id, arg = "id") {
  if (!rlang::is_string(id) || is.na(id) || !nzchar(id)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a single non-empty string.",
        "i" = "See {.fn condepe_references} for the published references."
      ),
      call = NULL
    )
  }
  invisible(id)
}

#' Tabelas de referência publicadas pelo Observatório
#'
#' `condepe_references()` lista as tabelas de referência dos dados abertos:
#' as camadas geográficas (rodovias, hidrografia, terras indígenas, ...) e as
#' tabelas de apoio sem geometria, como a Classificação Brasileira de
#' Ocupações (`"cbo2002"`) e os dicionários dos cubos da RAIS.
#' `condepe_reference()` lê uma delas como tibble.
#'
#' Para as camadas com geometria, [condepe_layer()] devolve um objeto `sf`;
#' `condepe_reference()` devolve só os atributos, sem a coluna de geometria.
#'
#' @param refresh Se `TRUE`, ignora o cache e consulta o servidor.
#' @returns `condepe_references()`: um tibble com `id`, `descricao`,
#'   `fonte_original`, `linhas`, `unidade`, `geometria` (se há geometria;
#'   `NA` quando o catálogo não descreve as colunas da referência) e
#'   `formatos` (os formatos publicados, separados por vírgula). Zero linhas,
#'   com aviso, se o Observatório não responder.
#'
#'   `condepe_reference()`: um tibble com as colunas publicadas, com
#'   `attr(x, "version")` igual à versão do catálogo; `NULL`, com aviso, se a
#'   referência não puder ser obtida.
#' @note Desde a 0.1.2. A versão 0.1.0 do CRAN não tem esta função: instale a do
#'   GitHub, `pak::pak("StrategicProjects/condepe-r")`.
#' @examplesIf interactive()
#' condepe_references()
#' condepe_reference("cbo2002")
#' @export
condepe_references <- function(refresh = FALSE) {
  condepe_check_flag(refresh)
  cat <- condepe_catalog_json(refresh = refresh)
  refs <- if (is.null(cat)) list() else cat$referencias
  txt <- function(nome) {
    vapply(refs, function(r) as.character(condepe_or_na(r[[nome]])), character(1))
  }
  out <- tibble::tibble(
    id = txt("id"),
    descricao = txt("descricao"),
    fonte_original = txt("fonte_original"),
    linhas = vapply(refs, function(r) as.integer(condepe_or_na(r$linhas)), integer(1)),
    unidade = txt("unidade"),
    geometria = vapply(refs, condepe_ref_has_geometry, logical(1)),
    formatos = vapply(refs, function(r) {
      paste(vapply(r$arquivos, function(a) as.character(condepe_or_na(a$formato)), character(1)), collapse = ", ")
    }, character(1))
  )
  if (!is.null(cat)) attr(out, "version") <- cat$versao
  out
}

#' @rdname condepe_references
#' @param id Identificador da referência, como em `condepe_references()$id`.
#' @export
condepe_reference <- function(id, refresh = FALSE) {
  condepe_check_id(id)
  cat <- condepe_catalog_json(refresh = refresh)
  if (is.null(cat)) {
    return(NULL)
  }
  ref <- condepe_find_reference(cat, id)
  if (!condepe_ref_has_parquet(ref)) {
    cli::cli_warn(
      "A refer\u00eancia {.val {id}} n\u00e3o tem arquivo Parquet no cat\u00e1logo; devolvendo {.code NULL}.",
      class = "condepe_warning_format"
    )
    return(NULL)
  }
  local <- condepe_reference_file(ref, cat$versao, refresh = refresh)
  if (is.null(local)) {
    return(NULL)
  }
  r <- as.data.frame(nanoparquet::read_parquet(local))
  if ("geom" %in% names(r)) {
    r$geom <- NULL
    condepe_inform(c("i" = "{.val {id}} tem geometria: {.code condepe_layer({.val {id}})} devolve o {.cls sf}."))
  }
  out <- tibble::as_tibble(r)
  attr(out, "version") <- cat$versao
  out
}

#' A referência tem geometria? (coluna `geom` declarada ou GeoJSON publicado)
#' @noRd
#' @returns `TRUE`, `FALSE` ou `NA` quando o catálogo não descreve as colunas
#'   da referência: aí só o próprio arquivo diz.
#' @noRd
condepe_ref_has_geometry <- function(ref) {
  colunas <- vapply(ref$colunas, function(c) as.character(condepe_or_na(c$nome)), character(1))
  formatos <- vapply(ref$arquivos, function(a) as.character(condepe_or_na(a$formato)), character(1))
  if ("geom" %in% colunas || "geojson" %in% formatos) {
    return(TRUE)
  }
  if (length(colunas) == 0L) NA else FALSE
}

#' A entrada de uma referência no catálogo, ou erro com as que existem
#' @noRd
condepe_find_reference <- function(cat, id) {
  ids <- vapply(cat$referencias, function(r) as.character(condepe_or_na(r$id)), character(1))
  if (!id %in% ids) {
    cli::cli_abort(
      c(
        "Refer\u00eancia desconhecida: {.val {id}}.",
        "i" = "Veja {.fn condepe_references}."
      ),
      call = NULL
    )
  }
  cat$referencias[[match(id, ids)]]
}

#' @noRd
condepe_ref_has_parquet <- function(ref) {
  any(vapply(ref$arquivos, function(a) identical(a$formato, "parquet"), logical(1)))
}

#' O Parquet de uma referência, conferido e em cache; `NULL` sem rede
#' @noRd
condepe_reference_file <- function(ref, version, refresh = FALSE,
                                   error_call = rlang::caller_env()) {
  parquet <- Filter(function(a) identical(a$formato, "parquet"), ref$arquivos)
  if (length(parquet) == 0L) {
    return(NULL)
  }
  condepe_cached_file(
    parquet[[1]]$caminho, parquet[[1]]$sha256, version,
    refresh = refresh, error_call = error_call
  )
}
