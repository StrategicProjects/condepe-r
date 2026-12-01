#' Pasta de cache do condepe
#'
#' O catálogo e os arquivos Parquet do Observatório ficam em cache em disco,
#' uma pasta por versão do catálogo; os arquivos de versões antigas são
#' apagados quando uma versão nova é baixada. O local segue
#' [tools::R_user_dir()], como exige a política do CRAN, e pode ser trocado
#' com `options(condepe.cache_dir = )` ou a variável `CONDEPE_CACHE_DIR`.
#'
#' O pacote só apaga o que ele mesmo criou. O que ele grava na pasta fica
#' registrado no arquivo `.condepe-cache`, e tanto a limpeza automática das
#' versões antigas quanto `condepe_cache_clear()` se limitam a esse registro:
#' outros arquivos e subpastas que estejam na mesma pasta não são tocados.
#' Numa pasta sem o registro, `condepe_cache_clear()` avisa e não apaga nada.
#'
#' @returns O caminho da pasta de cache (invisível em `condepe_cache_clear()`).
#' @examples
#' condepe_cache_dir()
#' @export
condepe_cache_dir <- function() {
  getOption(
    "condepe.cache_dir",
    Sys.getenv("CONDEPE_CACHE_DIR", tools::R_user_dir("condepe", "cache"))
  )
}

#' @rdname condepe_cache_dir
#' @export
condepe_cache_clear <- function() {
  dir <- condepe_cache_dir()
  if (!dir.exists(dir)) {
    condepe_inform(c("i" = "No condepe cache found at {.path {dir}}."))
    return(invisible(dir))
  }
  registro <- condepe_cache_registry(dir)
  if (is.null(registro)) registro <- condepe_cache_adopt(dir)
  if (is.null(registro)) {
    cli::cli_warn(
      c(
        "!" = "{.path {dir}} n\u00e3o tem o registro do cache do condepe ({.file .condepe-cache}).",
        "i" = "Nada foi apagado: o pacote s\u00f3 remove o que ele mesmo criou."
      ),
      class = "condepe_warning_cache"
    )
    return(invisible(dir))
  }
  for (nome in registro[condepe_is_component(registro)]) {
    unlink(file.path(dir, nome), recursive = TRUE)
  }
  unlink(file.path(dir, condepe_cache_marker))
  # A pasta só sai se ficou vazia: o resto não é do pacote.
  if (length(list.files(dir, all.files = TRUE, no.. = TRUE)) == 0L) {
    unlink(dir, recursive = TRUE)
  }
  condepe_inform(c("v" = "Cleared condepe cache at {.path {dir}}."))
  invisible(dir)
}

#' Registro do que o pacote criou na pasta de cache
#'
#' `.condepe-cache` lista, um por linha, os itens de primeiro nível que o
#' pacote gravou (`catalogo.json`, a pasta de cada versão, `malha`). Só eles
#' são apagados: a pasta pode ser compartilhada com outros conteúdos.
#' @noRd
condepe_cache_marker <- ".condepe-cache"

#' @returns Os itens registrados; `NULL` se a pasta não tem o registro.
#' @noRd
condepe_cache_registry <- function(dir = condepe_cache_dir()) {
  arq <- file.path(dir, condepe_cache_marker)
  if (!file.exists(arq)) {
    return(NULL)
  }
  linhas <- tryCatch(readLines(arq, warn = FALSE, encoding = "UTF-8"), error = function(cnd) character())
  unique(linhas[nzchar(linhas) & !startsWith(linhas, "#")])
}

#' @noRd
condepe_cache_write_registry <- function(dir, itens) {
  condepe_write_atomic(
    charToRaw(paste0(paste(c(
      "# Cache do pacote condepe (R). Itens criados pelo pacote nesta pasta, um por linha;",
      "# s\u00f3 eles s\u00e3o apagados por condepe_cache_clear() e pela limpeza de vers\u00f5es antigas.",
      unique(itens)
    ), collapse = "\n"), "\n")),
    file.path(dir, condepe_cache_marker)
  )
}

#' Cache de uma versão anterior do pacote, sem registro
#'
#' Na pasta padrão ([tools::R_user_dir()]), que é só do pacote, tudo o que
#' está lá é adotado. Numa pasta escolhida pelo usuário nada é adotado às
#' cegas: os itens entram no registro à medida que o pacote os usa.
#' @returns Os itens adotados (registro já gravado), ou `NULL`.
#' @noRd
condepe_cache_adopt <- function(dir) {
  padrao <- tools::R_user_dir("condepe", "cache")
  if (!identical(normalizePath(dir, mustWork = FALSE), normalizePath(padrao, mustWork = FALSE))) {
    return(NULL)
  }
  itens <- list.files(dir, all.files = TRUE, no.. = TRUE)
  itens <- setdiff(itens, condepe_cache_marker)
  condepe_cache_write_registry(dir, itens)
  itens
}

#' Registra um item de primeiro nível como criado pelo pacote
#' @noRd
condepe_cache_register <- function(nome) {
  dir <- condepe_cache_dir()
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  atuais <- condepe_cache_registry(dir)
  if (is.null(atuais)) atuais <- condepe_cache_adopt(dir)
  if (!nome %in% atuais) {
    condepe_cache_write_registry(dir, c(atuais, nome))
  }
  invisible(nome)
}

#' Um nome serve de componente de caminho? (sem separador, `.`/`..`, vazio)
#' @noRd
condepe_is_component <- function(x) {
  is.character(x) & !is.na(x) & nzchar(x) & !x %in% c(".", "..") &
    !grepl("[/\\\\[:cntrl:]]", x) & !grepl("^~|^[A-Za-z]:", x)
}

#' Recusa caminho que sairia da pasta de cache
#'
#' `versao`, `caminho`, `edicao` e `arquivo` vêm do catálogo e do manifesto
#' (JSON baixado da rede) e viram caminhos em disco. Cada componente é
#' conferido antes de qualquer leitura ou escrita: nada de `..`, de caminho
#' absoluto, de barra invertida ou de letra de unidade.
#' @param path Caminho relativo com `/` (ou um único componente).
#' @param single Se `TRUE`, `path` tem de ser um componente só.
#' @returns `path`, ou erro de classe `condepe_error_integrity`.
#' @noRd
condepe_safe_rel <- function(path, what = "path", single = FALSE,
                             error_call = rlang::caller_env()) {
  ok <- rlang::is_string(path) && !is.na(path) && nzchar(path)
  if (ok) {
    partes <- strsplit(path, "/", fixed = TRUE)[[1]]
    ok <- length(partes) >= 1L && all(condepe_is_component(partes)) &&
      !startsWith(path, "/") && !endsWith(path, "/") &&
      (!isTRUE(single) || length(partes) == 1L)
  }
  if (!ok) {
    cli::cli_abort(
      c(
        "Unsafe {what} in the published metadata: {.val {as.character(path)}}.",
        "i" = "Nothing was written. The catalogue or manifest may be corrupted."
      ),
      class = "condepe_error_integrity",
      call = error_call
    )
  }
  path
}

#' Grava num temporário da mesma pasta e troca pelo destino
#'
#' O temporário tem nome único (dois processos não disputam o mesmo arquivo)
#' e o destino nunca fica pela metade.
#' @noRd
condepe_write_atomic <- function(raw, dest, error_call = rlang::caller_env()) {
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(pattern = ".condepe-tmp-", tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)
  writeBin(raw, tmp)
  condepe_move(tmp, dest, error_call = error_call)
}

#' @noRd
condepe_move <- function(tmp, dest, error_call = rlang::caller_env()) {
  ok <- suppressWarnings(file.rename(tmp, dest))
  if (!isTRUE(ok)) {
    # Em alguns sistemas o rename não substitui um destino existente.
    ok <- suppressWarnings(file.copy(tmp, dest, overwrite = TRUE))
    unlink(tmp)
  }
  if (!isTRUE(ok)) {
    cli::cli_abort("Could not write {.path {dest}}.", call = error_call)
  }
  invisible(dest)
}

#' Lê um JSON do cache; arquivo ausente, truncado ou sem os campos esperados
#' vale como "não há"
#' @noRd
condepe_read_json <- function(path, campos) {
  if (!file.exists(path)) {
    return(NULL)
  }
  x <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE), error = function(cnd) NULL)
  if (!is.list(x) || !all(campos %in% names(x))) {
    return(NULL)
  }
  x
}

#' Idade de um arquivo, em segundos (`Inf` se não existe)
#' @noRd
condepe_file_age <- function(path) {
  if (!file.exists(path)) {
    return(Inf)
  }
  as.numeric(difftime(Sys.time(), file.mtime(path), units = "secs"))
}

#' The published catalogue, from the disk cache when recent enough
#'
#' A stale catalogue is used when the Observatory cannot be reached: the
#' files it lists are immutable per version and stay valid in the cache. A
#' cached catalogue that cannot be parsed (a truncated write) is discarded
#' and fetched again.
#' @returns The parsed catalogue (a list), or `NULL`.
#' @noRd
condepe_catalog_json <- function(refresh = FALSE, error_call = rlang::caller_env()) {
  path <- file.path(condepe_cache_dir(), "catalogo.json")
  campos <- c("versao", "fontes")
  if (!isTRUE(refresh) && condepe_file_age(path) < getOption("condepe.catalog_max_age", 6 * 3600)) {
    cat <- condepe_read_json(path, campos)
    if (!is.null(cat)) {
      return(cat)
    }
  }
  raw <- condepe_fetch("catalogo.json", error_call = error_call)
  if (is.null(raw)) {
    cat <- condepe_read_json(path, campos)
    if (!is.null(cat)) {
      condepe_inform(c("i" = "Using the cached catalogue."))
    }
    return(cat)
  }
  cat <- tryCatch(jsonlite::fromJSON(rawToChar(raw), simplifyVector = FALSE), error = function(cnd) NULL)
  if (!is.list(cat) || is.null(cat$versao) || is.null(cat$fontes)) {
    cli::cli_abort("Unexpected catalogue format (no {.field versao}/{.field fontes}).", call = NULL)
  }
  condepe_cache_register("catalogo.json")
  condepe_write_atomic(raw, path, error_call = error_call)
  cat
}

#' Path to a verified local copy of a catalogue file
#'
#' @returns The local path, or `NULL` when the file could not be fetched.
#' @noRd
condepe_cached_file <- function(path, sha256, version, refresh = FALSE,
                                error_call = rlang::caller_env()) {
  condepe_safe_rel(version, "version", single = TRUE, error_call = error_call)
  condepe_safe_rel(path, "file path", error_call = error_call)
  dest <- file.path(condepe_cache_dir(), version, path)
  if (!isTRUE(refresh) && file.exists(dest) && condepe_sha256(dest) == sha256) {
    condepe_cache_register(version)
    return(dest)
  }
  raw <- condepe_fetch(path, error_call = error_call)
  if (is.null(raw)) {
    return(NULL)
  }
  condepe_cache_register(version)
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(pattern = ".condepe-tmp-", tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)
  writeBin(raw, tmp)
  if (condepe_sha256(tmp) != sha256) {
    # The current tree moved on since this catalogue was cached (a new
    # version was published): the version's own tree is immutable.
    raw <- tryCatch(
      suppressWarnings(condepe_fetch(path, version = version, error_call = error_call)),
      error = function(cnd) NULL
    )
    if (!is.null(raw)) writeBin(raw, tmp)
  }
  if (condepe_sha256(tmp) != sha256) {
    cli::cli_abort(
      c(
        "{.path {path}} does not match the SHA-256 in the catalogue.",
        "i" = "The publication may be in progress; try again in a few minutes,
               or pass {.code refresh = TRUE} to re-read the catalogue."
      ),
      class = "condepe_error_integrity",
      call = error_call
    )
  }
  condepe_move(tmp, dest, error_call = error_call)
  condepe_cache_prune(version)
  dest
}

#' Apaga as pastas de versões superadas — só as que estão no registro
#' @noRd
condepe_cache_prune <- function(version) {
  dir <- condepe_cache_dir()
  registro <- condepe_cache_registry(dir)
  velhas <- setdiff(registro, c(version, "malha", "catalogo.json"))
  velhas <- velhas[condepe_is_component(velhas)]
  if (length(velhas) == 0L) {
    return(invisible())
  }
  unlink(file.path(dir, velhas), recursive = TRUE)
  condepe_cache_write_registry(dir, setdiff(registro, velhas))
  invisible()
}

#' SHA-256 of a file
#'
#' `openssl` comes with `httr2`; `tools::sha256sum()` would need R 4.5.
#' @noRd
condepe_sha256 <- function(path) {
  con <- file(path, open = "rb")
  on.exit(close(con))
  # unclass(): the openssl `hash` class survives as.character().
  paste(unclass(openssl::sha256(con)), collapse = "")
}
