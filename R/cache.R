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
  sobrou <- condepe_cache_remove(dir, registro)
  if (length(sobrou) > 0L) {
    # O que não saiu continua registrado: uma nova tentativa ainda o alcança.
    condepe_cache_write_registry(dir, sobrou)
    cli::cli_warn(
      c(
        "!" = "N\u00e3o foi poss\u00edvel apagar do cache: {.file {sobrou}}.",
        "i" = "O arquivo pode estar em uso ou sem permiss\u00e3o de escrita."
      ),
      class = "condepe_warning_cache"
    )
    return(invisible(dir))
  }
  unlink(file.path(dir, condepe_cache_marker), expand = FALSE)
  # A pasta só sai se ficou vazia: o resto não é do pacote.
  if (length(list.files(dir, all.files = TRUE, no.. = TRUE)) == 0L) {
    unlink(dir, recursive = TRUE, expand = FALSE)
  }
  condepe_inform(c("v" = "Cleared condepe cache at {.path {dir}}."))
  invisible(dir)
}

#' Apaga itens registrados, pelo nome literal
#'
#' `expand = FALSE`: `unlink()` expande curingas por padrão, e um `*` no
#' registro apagaria a pasta inteira.
#' @returns Os itens que continuam no disco (a remoção falhou).
#' @noRd
condepe_cache_remove <- function(dir, itens) {
  itens <- itens[condepe_is_component(itens)]
  for (nome in itens) {
    unlink(file.path(dir, nome), recursive = TRUE, expand = FALSE)
  }
  itens[file.exists(file.path(dir, itens))]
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
  # Só o que as versões anteriores gravavam: o catálogo, a malha e as pastas
  # com nome de versão do catálogo.
  itens <- list.files(dir, all.files = TRUE, no.. = TRUE)
  itens <- itens[itens %in% c("catalogo.json", "malha") | condepe_is_version(itens)]
  condepe_cache_write_registry(dir, itens)
  itens
}

#' Nome de versão do catálogo (`AAAA-MM-DD_HHMMSS`): ordena no tempo
#' @noRd
condepe_is_version <- function(x) {
  grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{6}$", x)
}

#' Cria (se preciso) um item de primeiro nível e o registra como do pacote
#'
#' Uma pasta que já existia sem estar no registro não é do pacote, mesmo com
#' o nome de uma versão ou `malha`: ele pode ler e gravar arquivos lá, mas não
#' a registra, e por isso nunca a apaga. O registro é lido de novo no momento
#' da escrita; dois processos gravando ao mesmo tempo podem perder uma
#' entrada, e o efeito é só deixar de apagar uma pasta.
#' @param pasta `TRUE` para uma pasta; `FALSE` para um arquivo que o pacote
#'   sempre regrava por inteiro (`catalogo.json`).
#' @noRd
condepe_cache_register <- function(nome, pasta = TRUE) {
  dir <- condepe_cache_dir()
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  atuais <- condepe_cache_registry(dir)
  if (is.null(atuais)) atuais <- condepe_cache_adopt(dir)
  if (nome %in% atuais) {
    return(invisible(nome))
  }
  if (isTRUE(pasta)) {
    alvo <- file.path(dir, nome)
    if (file.exists(alvo)) {
      return(invisible(nome)) # já estava lá, de outra origem: não é nosso
    }
    dir.create(alvo, recursive = TRUE, showWarnings = FALSE)
  }
  condepe_cache_write_registry(dir, c(condepe_cache_registry(dir), nome))
  invisible(nome)
}

#' O destino resolvido fica dentro da pasta de cache?
#'
#' A conferência textual dos componentes não vê um link simbólico (ou
#' junction) posto dentro do cache: aqui a pasta do destino, já criada, é
#' resolvida no sistema de arquivos e comparada com a raiz.
#' @noRd
condepe_check_contained <- function(dest, error_call = rlang::caller_env()) {
  raiz <- normalizePath(condepe_cache_dir(), winslash = "/", mustWork = FALSE)
  pasta <- normalizePath(dirname(dest), winslash = "/", mustWork = FALSE)
  if (!identical(pasta, raiz) && !startsWith(pasta, paste0(sub("/+$", "", raiz), "/"))) {
    cli::cli_abort(
      c(
        "{.path {dest}} resolve para fora da pasta de cache.",
        "i" = "H\u00e1 um link dentro do cache apontando para outro lugar; nada foi gravado."
      ),
      class = "condepe_error_integrity",
      call = error_call
    )
  }
  invisible(dest)
}

#' Um nome serve de componente de caminho? (sem separador, `.`/`..`, vazio)
#' @noRd
condepe_is_component <- function(x) {
  # Sem curingas (`*`, `?`, `[`): os nomes vão a funções que os expandem.
  is.character(x) & !is.na(x) & nzchar(x) & !x %in% c(".", "..") &
    !grepl("[/\\\\*?\\[[:cntrl:]]", x) & !grepl("^~|^[A-Za-z]:", x)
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
  condepe_check_contained(dest, error_call = error_call)
  tmp <- tempfile(pattern = ".condepe-tmp-", tmpdir = dirname(dest))
  on.exit(unlink(tmp, expand = FALSE), add = TRUE)
  writeBin(raw, tmp)
  condepe_move(tmp, dest, error_call = error_call)
}

#' @noRd
condepe_move <- function(tmp, dest, error_call = rlang::caller_env()) {
  ok <- suppressWarnings(file.rename(tmp, dest))
  if (!isTRUE(ok)) {
    # Sem cópia por cima do destino: ela deixaria o arquivo pela metade para
    # quem o estivesse lendo. Se o destino já tem o mesmo conteúdo (outro
    # processo chegou antes), está feito; senão, falha preservando o que havia.
    igual <- file.exists(dest) && identical(condepe_sha256(dest), condepe_sha256(tmp))
    unlink(tmp, expand = FALSE)
    if (!igual) {
      cli::cli_abort(
        c(
          "Could not write {.path {dest}}.",
          "i" = "The file may be open in another process; the previous copy was kept."
        ),
        call = error_call
      )
    }
  }
  invisible(dest)
}

#' Lê um JSON do cache; arquivo ausente, truncado ou sem os campos esperados
#' vale como "não há"
#' @noRd
condepe_read_json <- function(path, valido) {
  if (!file.exists(path)) {
    return(NULL)
  }
  x <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE), error = function(cnd) NULL)
  if (!isTRUE(valido(x))) {
    return(NULL)
  }
  x
}

#' O catálogo tem a estrutura que o pacote lê?
#'
#' A mesma conferência vale para o que chega da rede e para o que está no
#' cache: `versao` é um texto, e cada fonte e cada referência é um objeto com
#' identificador.
#' @noRd
condepe_valid_catalog <- function(x) {
  com_id <- function(itens, campo) {
    is.list(itens) && all(vapply(itens, function(i) is.list(i) && rlang::is_string(i[[campo]]), logical(1)))
  }
  is.list(x) && rlang::is_string(x$versao) && nzchar(x$versao) &&
    com_id(x$fontes, "id_fonte") &&
    (is.null(x$referencias) || com_id(x$referencias, "id"))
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
  if (!isTRUE(refresh) && condepe_file_age(path) < getOption("condepe.catalog_max_age", 6 * 3600)) {
    cat <- condepe_read_json(path, condepe_valid_catalog)
    if (!is.null(cat)) {
      # Um catálogo válido nesse nome é do pacote, também o de versões
      # anteriores, que não tinham registro.
      condepe_cache_register("catalogo.json", pasta = FALSE)
      return(cat)
    }
  }
  raw <- condepe_fetch("catalogo.json", error_call = error_call)
  if (is.null(raw)) {
    cat <- condepe_read_json(path, condepe_valid_catalog)
    if (!is.null(cat)) {
      condepe_inform(c("i" = "Using the cached catalogue."))
    }
    return(cat)
  }
  cat <- tryCatch(jsonlite::fromJSON(rawToChar(raw), simplifyVector = FALSE), error = function(cnd) NULL)
  if (!condepe_valid_catalog(cat)) {
    # Nada é gravado: a cópia válida que houver no cache continua lá.
    cli::cli_abort("Unexpected catalogue format (no {.field versao}/{.field fontes}).", call = NULL)
  }
  condepe_cache_register("catalogo.json", pasta = FALSE)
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
    return(dest)
  }
  # O arquivo corrente pode ter saído de `atual/` (a fonte foi retirada numa
  # publicação posterior): a árvore da própria versão é imutável e é tentada
  # antes de desistir. O aviso de rede fica para a última tentativa.
  raw <- withCallingHandlers(
    condepe_fetch(path, error_call = error_call),
    condepe_error_http = function(w) invokeRestart("muffleWarning")
  )
  da_versao <- is.null(raw)
  if (da_versao) {
    raw <- condepe_fetch(path, version = version, error_call = error_call)
  }
  if (is.null(raw)) {
    return(NULL)
  }
  condepe_cache_register(version)
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  condepe_check_contained(dest, error_call = error_call)
  tmp <- tempfile(pattern = ".condepe-tmp-", tmpdir = dirname(dest))
  on.exit(unlink(tmp, expand = FALSE), add = TRUE)
  writeBin(raw, tmp)
  if (!da_versao && condepe_sha256(tmp) != sha256) {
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

#' Apaga as pastas de versões superadas: só as registradas e só as anteriores
#'
#' O nome da versão ordena no tempo. Uma sessão que ainda está no catálogo
#' antigo e termina um download depois de outra já ter baixado a versão nova
#' não apaga a nova; item do registro sem nome de versão não é podado.
#' @noRd
condepe_cache_prune <- function(version) {
  dir <- condepe_cache_dir()
  registro <- condepe_cache_registry(dir)
  velhas <- registro[condepe_is_version(registro)]
  velhas <- if (condepe_is_version(version)) velhas[velhas < version] else character()
  if (length(velhas) == 0L) {
    return(invisible())
  }
  sobrou <- condepe_cache_remove(dir, velhas)
  # O que não saiu (arquivo em uso) segue registrado, para a próxima poda.
  condepe_cache_write_registry(dir, setdiff(condepe_cache_registry(dir), setdiff(velhas, sobrou)))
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
