#' Malha municipal da Condepe e do IBGE
#' @noRd
condepe_malha_url <- "https://cf.pe.gov.br/downloads/malha-municipal"
condepe_ibge_malha_url <- "https://servicodados.ibge.gov.br/api/v3/malhas/estados/26"

#' Malha municipal de Pernambuco
#'
#' Os polígonos dos 185 municípios, prontos para juntar aos dados do
#' Observatório pelo código IBGE. Duas origens:
#'
#' * `"condepe"` (padrão): a Malha Municipal de Pernambuco publicada pela
#'   Condepe/Fidem em <https://cf.pe.gov.br/dados>, na edição corrente do
#'   manifesto (a versão fica em `attr(x, "version")`). O arquivo é
#'   conferido pelo SHA-256 do manifesto e fica em cache por edição. O
#'   manifesto também fica em cache (6 horas, como o catálogo): sem rede, vale
#'   a edição que já estiver em disco.
#' * `"ibge"`: a malha da API de malhas do IBGE, na qualidade pedida. Os
#'   nomes vêm de [condepe_localities()].
#'
#' Com `level`, os municípios são dissolvidos na regionalização pedida (veja
#' [condepe_regions()]): Regiões de Desenvolvimento, meso e microrregiões,
#' regiões imediatas e intermediárias, regiões e macrorregiões de saúde,
#' Gerências Regionais de Educação, regiões fiscais, Diretorias Regionais de
#' Operações do DER, regiões metropolitanas ou Unidades de Planejamento do
#' PERH. As regiões herdam exatamente as divisas da malha municipal escolhida.
#'
#' @section Geometria esférica (s2):
#' A malha da Condepe/Fidem é planar: as divisas vêm de um único levantamento
#' e todos os polígonos são válidos nas operações planas. Com o `sf` no padrão
#' (s2 ligado), alguns polígonos (10 dos 185 na edição `2025-v4`) não passam
#' em `sf::st_is_valid()` e operações como `st_intersection()` podem falhar
#' neles. Para operar sobre a malha, desligue o s2
#' (`sf::sf_use_s2(FALSE)`) ou conserte antes com `sf::st_make_valid()`. O
#' pacote já faz isso ao dissolver as regiões (`level`).
#'
#' @param level `"municipio"` (padrão) ou uma das regionalizações de
#'   [condepe_regions()]: `"rd"`, `"mesorregiao"`, `"microrregiao"`,
#'   `"regiao_intermediaria"`, `"regiao_imediata"`, `"regiao_saude"`,
#'   `"macrorregiao_saude"`, `"gre"`, `"regiao_fiscal"`, `"dro"`, `"rm"`,
#'   `"up_perh"`.
#' @param source `"condepe"` ou `"ibge"`.
#' @param quality Só para `source = "ibge"`: `"intermediaria"` (padrão,
#'   cerca de 200 KB), `"minima"` ou `"maxima"`.
#' @param noronha Se `FALSE`, deixa de fora Fernando de Noronha (2605459),
#'   que fica a 545 km da costa e espreme o continente nos mapas do estado.
#' @param refresh Se `TRUE`, baixa de novo mesmo que haja cópia em cache
#'   (o manifesto, a malha e, com `level`, a tabela de regiões).
#' @returns Um objeto `sf` com `cd_municipio_ibge`, `nm_municipio` e a
#'   geometria (WGS 84); com `level`, uma linha por região, com `regiao`,
#'   `n_municipios` e a geometria. `NULL`, com aviso, se a malha não puder ser obtida.
#'   Requer o pacote `sf`.
#' @seealso [condepe_add_geometry()] para juntar dados à malha.
#' @examplesIf interactive() && requireNamespace("sf", quietly = TRUE)
#' malha <- condepe_geometry(noronha = FALSE)
#' plot(malha["nm_municipio"], main = "Pernambuco")
#' rd <- condepe_geometry("rd", noronha = FALSE)
#' plot(rd["regiao"], main = "Regiões de Desenvolvimento")
#' @export
condepe_geometry <- function(level = "municipio", source = c("condepe", "ibge"),
                             quality = c("intermediaria", "minima", "maxima"),
                             noronha = TRUE, refresh = FALSE) {
  rlang::check_installed("sf", reason = "para ler a malha municipal.")
  level <- rlang::arg_match(level, c("municipio", names(condepe_levels)))
  condepe_check_flag(noronha)
  condepe_check_flag(refresh)
  source <- rlang::arg_match(source)
  quality <- rlang::arg_match(quality)
  malha <- if (source == "condepe") {
    condepe_geometry_condepe(refresh = refresh)
  } else {
    condepe_geometry_ibge(quality = quality, refresh = refresh)
  }
  if (is.null(malha)) {
    return(NULL)
  }
  if (!isTRUE(noronha)) {
    versao <- attr(malha, "version")
    malha <- malha[malha$cd_municipio_ibge != "2605459", ]
    row.names(malha) <- NULL
    attr(malha, "version") <- versao
  }
  if (level == "municipio") {
    return(malha)
  }
  condepe_dissolve(malha, level, refresh = refresh)
}

#' Dissolve a malha municipal numa regionalização
#' @noRd
condepe_dissolve <- function(malha, level, refresh = FALSE) {
  versao <- attr(malha, "version")
  reg <- condepe_regions(level, refresh = refresh)
  malha$regiao <- reg$regiao[match(malha$cd_municipio_ibge, reg$cd_municipio_ibge)]
  malha <- malha[!is.na(malha$regiao), ]
  # Divisas compartilhadas somem na união; s2 desligado porque a malha é
  # planar (as divisas vêm de um único levantamento) e a união esférica
  # deixaria lascas finas entre municípios vizinhos.
  s2 <- suppressMessages(sf::sf_use_s2(FALSE))
  on.exit(suppressMessages(sf::sf_use_s2(s2)))
  grupos <- split(seq_len(nrow(malha)), malha$regiao)
  # Buffer de ~1 m (1e-5 grau) antes da união e desfeito depois: fecha vãos
  # milimétricos entre municípios vizinhos, que deixariam riscos dentro da
  # região dissolvida.
  dissolver <- function(i) {
    g <- sf::st_make_valid(sf::st_geometry(malha)[i])
    suppressMessages(suppressWarnings(
      sf::st_make_valid(sf::st_buffer(sf::st_union(sf::st_buffer(g, 1e-5)), -1e-5))
    ))
  }
  geoms <- lapply(grupos, dissolver)
  out <- sf::st_sf(
    regiao = names(grupos),
    n_municipios = lengths(grupos),
    geometry = do.call(c, geoms),
    crs = sf::st_crs(malha)
  )
  row.names(out) <- NULL
  attr(out, "version") <- versao
  attr(out, "level") <- level
  out
}

#' Malha da Condepe: manifesto -> GeoJSON da edição corrente
#'
#' O manifesto novo só substitui o que está no cache depois de a malha da
#' edição que ele aponta estar baixada e conferida: se o download dela falha,
#' a edição anterior, íntegra em disco, continua valendo.
#' @noRd
condepe_geometry_condepe <- function(refresh = FALSE, error_call = rlang::caller_env()) {
  path <- file.path(condepe_cache_dir(), "malha", "manifest.json")
  guardado <- condepe_read_json(path, condepe_valid_manifest)
  recente <- condepe_file_age(path) < getOption("condepe.catalog_max_age", 6 * 3600)
  novo <- NULL
  if (isTRUE(refresh) || is.null(guardado) || !recente) {
    raw <- condepe_quiet_http(
      condepe_fetch_url(condepe_malha_url, "manifest.json", error_call = error_call),
      quiet = !is.null(guardado)
    )
    if (!is.null(raw)) {
      novo <- tryCatch(jsonlite::fromJSON(rawToChar(raw), simplifyVector = FALSE), error = function(cnd) NULL)
      if (!condepe_valid_manifest(novo)) {
        cli::cli_abort(
          "Formato inesperado do manifesto da malha (sem a edi\u00e7\u00e3o corrente em GeoJSON).",
          call = NULL
        )
      }
    }
  }
  if (!is.null(novo)) {
    local <- condepe_malha_file(novo, refresh = refresh, quiet = !is.null(guardado), error_call = error_call)
    if (!is.null(local)) {
      condepe_cache_register("malha")
      condepe_write_atomic(raw, path, error_call = error_call)
      return(condepe_read_malha(local))
    }
  }
  if (is.null(guardado)) {
    return(NULL)
  }
  # Sem rede (ou a edição nova não baixou): o que já está conferido em disco.
  local <- condepe_malha_file(guardado, refresh = FALSE, offline = TRUE, error_call = error_call)
  if (is.null(local)) {
    cli::cli_warn(
      c(
        "!" = "A malha municipal n\u00e3o p\u00f4de ser baixada e n\u00e3o h\u00e1 c\u00f3pia conferida em cache.",
        "i" = "Devolvendo {.code NULL}."
      ),
      class = "condepe_error_http",
      call = error_call
    )
    return(NULL)
  }
  if (is.null(novo) && (isTRUE(refresh) || !recente)) {
    condepe_inform(c("i" = "Sem rede: usando a malha em cache (edi\u00e7\u00e3o {local$edicao})."))
  }
  condepe_read_malha(local)
}

#' A edição corrente de um manifesto e o seu GeoJSON
#'
#' `corrente` é a edição padronizada (cd_municipio_ibge, nm_municipio); o
#' manifesto antigo só tem `atual`, com as colunas de origem (cod_munici).
#' @returns `list(edicao, arquivo, sha256)`, ou `NULL`.
#' @noRd
condepe_manifest_edition <- function(manifesto) {
  if (!is.list(manifesto) || !is.list(manifesto$versoes)) {
    return(NULL)
  }
  edicao <- if (is.null(manifesto$corrente)) manifesto$atual else manifesto$corrente
  if (!rlang::is_string(edicao)) {
    return(NULL)
  }
  atual <- Filter(function(v) is.list(v) && identical(v$id, edicao), manifesto$versoes)
  geojson <- if (length(atual)) {
    Filter(function(f) is.list(f) && identical(f$tipo, "geojson"), atual[[1]]$formatos)
  } else {
    list()
  }
  if (length(geojson) == 0L || !rlang::is_string(geojson[[1]]$arquivo) || !rlang::is_string(geojson[[1]]$sha256)) {
    return(NULL)
  }
  list(edicao = edicao, arquivo = geojson[[1]]$arquivo, sha256 = geojson[[1]]$sha256)
}

#' @noRd
condepe_valid_manifest <- function(x) !is.null(condepe_manifest_edition(x))

#' O GeoJSON da edição do manifesto, conferido e em cache
#' @param offline Se `TRUE`, só o que já está em disco.
#' @returns `list(dest, edicao)`, ou `NULL` quando não há como obtê-lo.
#' @noRd
condepe_malha_file <- function(manifesto, refresh = FALSE, offline = FALSE, quiet = FALSE,
                               error_call = rlang::caller_env()) {
  ed <- condepe_manifest_edition(manifesto)
  # `edicao` e `arquivo` vêm do manifesto (rede) e viram caminho em disco.
  condepe_safe_rel(ed$edicao, "edition", single = TRUE, error_call = error_call)
  condepe_safe_rel(ed$arquivo, "file name", single = TRUE, error_call = error_call)
  dest <- file.path(condepe_cache_dir(), "malha", ed$edicao, ed$arquivo)
  em_cache <- file.exists(dest) && identical(condepe_sha256(dest), ed$sha256)
  if (isTRUE(offline)) {
    return(if (em_cache) list(dest = dest, edicao = ed$edicao))
  }
  if (isTRUE(refresh) || !em_cache) {
    # Com a malha conferida em disco, a falta de rede não é falha.
    corpo <- condepe_quiet_http(
      condepe_fetch_url(condepe_malha_url, paste0(ed$edicao, "/", ed$arquivo), error_call = error_call),
      quiet = em_cache || isTRUE(quiet)
    )
    if (is.null(corpo) && !em_cache) {
      return(NULL)
    }
    if (!is.null(corpo)) {
      if (!identical(paste(unclass(openssl::sha256(corpo)), collapse = ""), ed$sha256)) {
        cli::cli_abort(
          "A malha {.val {ed$arquivo}} n\u00e3o confere com o SHA-256 do manifesto.",
          class = "condepe_error_integrity", call = error_call
        )
      }
      condepe_cache_register("malha")
      condepe_write_atomic(corpo, dest, error_call = error_call)
    }
  }
  list(dest = dest, edicao = ed$edicao)
}

#' Lê o GeoJSON da malha da Condepe com as colunas do Observatório
#' @noRd
condepe_read_malha <- function(local) {
  malha <- sf::read_sf(local$dest, quiet = TRUE)
  padronizada <- "cd_municipio_ibge" %in% names(malha)
  out <- sf::st_sf(
    cd_municipio_ibge = as.character(if (padronizada) malha$cd_municipio_ibge else malha$cod_munici),
    nm_municipio = as.character(if (padronizada) malha$nm_municipio else malha$nom_munici),
    geometry = sf::st_geometry(malha)
  )
  out <- out[order(out$cd_municipio_ibge), ]
  row.names(out) <- NULL
  attr(out, "version") <- local$edicao
  attr(out, "source") <- "Condepe/Fidem, Malha Municipal de Pernambuco"
  out
}

#' Avalia `expr` calando o aviso de rede quando há cópia local para usar
#' @noRd
condepe_quiet_http <- function(expr, quiet = TRUE) {
  withCallingHandlers(
    expr,
    condepe_error_http = function(w) if (isTRUE(quiet)) invokeRestart("muffleWarning")
  )
}

#' Malha do IBGE: API de malhas v3, GeoJSON com `codarea`
#' @noRd
condepe_geometry_ibge <- function(quality, refresh = FALSE, error_call = rlang::caller_env()) {
  dest <- file.path(condepe_cache_dir(), "malha", paste0("ibge-", quality, ".geojson"))
  # Um arquivo em cache que não passa na conferência (truncado, de outra
  # resposta) vale como ausente.
  if (file.exists(dest) && !isTRUE(tryCatch(
    condepe_check_ibge_mesh(readBin(dest, "raw", file.size(dest))),
    error = function(cnd) FALSE
  ))) {
    unlink(dest, expand = FALSE)
  }
  if (isTRUE(refresh) || !file.exists(dest)) {
    query <- paste0(
      "?formato=application/vnd.geo%2Bjson&intrarregiao=municipio&qualidade=", quality
    )
    tem <- file.exists(dest)
    corpo <- condepe_quiet_http(
      condepe_fetch_url(condepe_ibge_malha_url, query, error_call = error_call),
      quiet = tem
    )
    if (is.null(corpo) && !tem) {
      return(NULL)
    }
    if (!is.null(corpo)) {
      # A resposta só entra no cache se for o que se pediu: um GeoJSON com os
      # 185 municípios de Pernambuco (uma página de erro com HTTP 200 não).
      condepe_check_ibge_mesh(corpo, error_call = error_call)
      condepe_cache_register("malha")
      condepe_write_atomic(corpo, dest, error_call = error_call)
    }
  }
  malha <- sf::read_sf(dest, quiet = TRUE)
  nomes <- condepe_localities()
  out <- sf::st_sf(
    cd_municipio_ibge = as.character(malha$codarea),
    nm_municipio = nomes$nm_municipio[match(malha$codarea, nomes$cd_municipio_ibge)],
    geometry = sf::st_geometry(malha)
  )
  out <- out[order(out$cd_municipio_ibge), ]
  row.names(out) <- NULL
  attr(out, "version") <- paste("IBGE, qualidade", quality)
  attr(out, "source") <- "IBGE, API de malhas"
  out
}

#' A resposta da API de malhas é um GeoJSON com os 185 `codarea` de PE?
#' @noRd
condepe_check_ibge_mesh <- function(raw, error_call = rlang::caller_env()) {
  gj <- tryCatch(jsonlite::fromJSON(rawToChar(raw), simplifyVector = FALSE), error = function(cnd) NULL)
  feicoes <- if (is.list(gj) && identical(gj$type, "FeatureCollection") && is.list(gj$features)) gj$features else list()
  cods <- vapply(feicoes, function(f) {
    as.character(condepe_or_na(if (is.list(f) && is.list(f$properties)) f$properties$codarea))
  }, character(1))
  poligono <- vapply(feicoes, function(f) {
    is.list(f) && is.list(f$geometry) && isTRUE(f$geometry$type %in% c("Polygon", "MultiPolygon")) &&
      length(f$geometry$coordinates) > 0L
  }, logical(1))
  # Os 185 códigos são os da tabela que vai com o pacote, não quaisquer 185.
  esperados <- condepe_regions_bundled()$cd_municipio_ibge
  if (anyNA(cods) || anyDuplicated(cods) || !setequal(cods, esperados) || !all(poligono)) {
    cli::cli_abort(
      c(
        "A API de malhas do IBGE n\u00e3o devolveu os 185 munic\u00edpios de Pernambuco.",
        "i" = "Nada foi gravado no cache. Tente de novo mais tarde ou use {.code source = \"condepe\"}."
      ),
      class = "condepe_error_integrity",
      call = error_call
    )
  }
  invisible(TRUE)
}

#' Junta dados do Observatório à malha municipal
#'
#' Recebe qualquer resultado do pacote que tenha `cd_municipio_ibge`
#' ([condepe_series()], [condepe_data()] ou uma agregação deles) e devolve um
#' objeto `sf` pronto para mapear, com uma linha por observação. Municípios
#' sem dado ficam com `NA` (`all = TRUE`) ou de fora (`all = FALSE`); linhas
#' do Estado (`"26"`) são descartadas, porque não têm polígono municipal.
#'
#' Para mapear regiões, agregue os dados por região (juntando
#' [condepe_regions()]) numa coluna `regiao` e passe `level`: a junção passa a
#' ser por `regiao`.
#'
#' @param x Um data frame com a coluna `cd_municipio_ibge` (ou `regiao`,
#'   quando `level` não é `"municipio"`).
#' @param level Como em [condepe_geometry()].
#' @param geometry A malha, por padrão `condepe_geometry(level, ...)`.
#' @param all Se `TRUE`, mantém os municípios sem dado (com `NA`).
#' @param ... Repassados a [condepe_geometry()] quando `geometry` não é dada
#'   (por exemplo, `source = "ibge"` ou `noronha = FALSE`).
#' @returns Um objeto `sf`. `attr(x, "version")` e `attr(x, "citation")`
#'   continuam sendo os dos dados, de modo que [condepe_cite()] cita a versão
#'   certa; a edição da malha fica em `attr(x, "geometry_version")`.
#' @examplesIf interactive() && requireNamespace("sf", quietly = TRUE)
#' tmi <- condepe_series(
#'   "datasus_mortalidade_infantil",
#'   "Taxa de mortalidade infantil (por mil nascidos vivos)",
#'   years = 2024
#' )
#' mapa <- condepe_add_geometry(tmi, noronha = FALSE)
#' plot(mapa["valor"])
#' @export
condepe_add_geometry <- function(x, level = "municipio", geometry = NULL, all = TRUE, ...) {
  rlang::check_installed("sf", reason = "para juntar os dados \u00e0 malha municipal.")
  condepe_check_flag(all)
  chave <- if (identical(level, "municipio")) "cd_municipio_ibge" else "regiao"
  if (!is.data.frame(x) || !chave %in% names(x)) {
    cli::cli_abort("{.arg x} precisa ser um data frame com a coluna {.field {chave}}.", call = NULL)
  }
  if (is.null(geometry)) geometry <- condepe_geometry(level, ...)
  if (is.null(geometry)) {
    return(NULL)
  }
  # `version` e `citation` continuam sendo os dos DADOS (é o que
  # condepe_cite() lê); a edição da malha vai em `geometry_version`.
  rotular <- function(out) {
    attr(out, "version") <- attr(x, "version")
    attr(out, "citation") <- attr(x, "citation")
    attr(out, "geometry_version") <- attr(geometry, "version")
    out
  }
  if (chave == "regiao") {
    return(rotular(merge(geometry, as.data.frame(x), by = "regiao", all.x = isTRUE(all))))
  }
  dados <- as.data.frame(x)
  dados <- dados[dados$cd_municipio_ibge != "26", , drop = FALSE]
  dados$nm_municipio <- NULL # vem da malha
  rotular(merge(geometry, dados, by = "cd_municipio_ibge", all.x = isTRUE(all)))
}
