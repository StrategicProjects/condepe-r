# Achados da revisão de código da 0.1.2: um teste por defeito confirmado.

test_that("curinga no registro não apaga a pasta inteira", {
  local_cache()
  dir <- condepe_cache_dir()
  dir.create(file.path(dir, "meu"), recursive = TRUE)
  writeLines("x", file.path(dir, "meu", "a.txt"))
  writeLines("x", file.path(dir, "b.txt"))
  expect_false(any(condepe_is_component(c("*", "a?", "x[1]"))))
  condepe_cache_write_registry(dir, c("*", "catalogo.json"))
  condepe_cache_clear()
  expect_true(file.exists(file.path(dir, "meu", "a.txt")))
  expect_true(file.exists(file.path(dir, "b.txt")))
  expect_error(condepe_cached_file("a/b.parquet", "x", "*"), class = "condepe_error_integrity")
})

test_that("pasta que já existia com nome de versão ou `malha` não vira do pacote", {
  skip_if_not_installed("sf")
  local_cache()
  dir <- condepe_cache_dir()
  for (p in c("2026-11-05_171049", "malha")) {
    dir.create(file.path(dir, p), recursive = TRUE)
    writeLines("x", file.path(dir, p, "notas.txt"))
  }
  httr2::local_mocked_responses(servidor_malha())
  condepe_data("sidra_populacao_estimada")
  condepe_geometry()
  expect_equal(condepe_cache_registry(), "catalogo.json")
  condepe_cache_clear()
  expect_true(file.exists(file.path(dir, "2026-11-05_171049", "notas.txt")))
  expect_true(file.exists(file.path(dir, "malha", "notas.txt")))
})

test_that("a poda só apaga versões anteriores à corrente", {
  local_cache()
  dir <- condepe_cache_dir()
  condepe_cache_register("2026-12-31_000000")  # outra sessão já baixou a versão nova
  condepe_cache_register("2026-10-01_000000")
  httr2::local_mocked_responses(servidor())
  condepe_data("sidra_populacao_estimada")    # esta sessão ainda está na 2026-11-05
  expect_true(dir.exists(file.path(dir, "2026-12-31_000000")))
  expect_false(dir.exists(file.path(dir, "2026-10-01_000000")))
  expect_setequal(condepe_cache_registry(), c("catalogo.json", "2026-12-31_000000", "2026-11-05_171049"))
})

test_that("link dentro do cache apontando para fora é recusado", {
  skip_on_os("windows")
  local_cache()
  fora <- withr::local_tempdir()
  dir <- condepe_cache_dir()
  dir.create(file.path(dir, "2026-11-05_171049"), recursive = TRUE)
  file.symlink(fora, file.path(dir, "2026-11-05_171049", "sidra_populacao_estimada"))
  httr2::local_mocked_responses(servidor())
  expect_error(condepe_data("sidra_populacao_estimada"), class = "condepe_error_integrity")
  expect_length(list.files(fora, all.files = TRUE, no.. = TRUE), 0L)
})

test_that("catálogo com estrutura inválida não é aceito nem substitui o que está no cache", {
  local_cache()
  expect_false(condepe_valid_catalog(list(versao = "v1", fontes = list(1))))
  expect_false(condepe_valid_catalog(list(versao = "v1", fontes = list(list(id_fonte = "a")), referencias = list("x"))))
  httr2::local_mocked_responses(servidor())
  condepe_catalog()
  bom <- readBin(file.path(condepe_cache_dir(), "catalogo.json"), "raw", 1e6)
  httr2::local_mocked_responses(function(req) {
    httr2::response(status_code = 200L, body = charToRaw('{"versao":"v1","fontes":[1]}'))
  })
  expect_error(condepe_catalog(refresh = TRUE), "Unexpected catalogue format")
  expect_identical(readBin(file.path(condepe_cache_dir(), "catalogo.json"), "raw", 1e6), bom)
  # no cache, estrutura inválida vale como ausente
  writeLines('{"versao":"v1","fontes":[1]}', file.path(condepe_cache_dir(), "catalogo.json"))
  httr2::local_mocked_responses(servidor())
  expect_equal(condepe_catalog()$id_fonte, "sidra_populacao_estimada")
})

test_that("arquivo que saiu de atual/ é lido da árvore da versão", {
  local_cache()
  base <- servidor()
  httr2::local_mocked_responses(function(req) {
    if (grepl("/atual/.*\\.parquet$", req$url) || grepl("mirror\\.test/main/.*\\.parquet$", req$url)) {
      return(httr2::response(status_code = 404L))
    }
    base(req)
  })
  expect_no_warning(df <- condepe_data("sidra_populacao_estimada"))
  expect_equal(nrow(df), 4L)
})

test_that("manifesto novo só é promovido depois de a malha dele estar em cache", {
  skip_if_not_installed("sf")
  local_cache()
  httr2::local_mocked_responses(servidor_malha())
  a <- condepe_geometry()
  manifesto_b <- charToRaw(jsonlite::toJSON(list(
    corrente = "2099-v9",
    versoes = list(list(id = "2099-v9", formatos = list(list(
      tipo = "geojson", arquivo = "malha-pe-2099-v9.geojson", sha256 = strrep("a", 64)
    ))))
  ), auto_unbox = TRUE))
  httr2::local_mocked_responses(function(req) {
    if (grepl("manifest\\.json$", req$url)) return(httr2::response(status_code = 200L, body = manifesto_b))
    httr2::response(status_code = 503L)  # a malha da edição nova não baixa
  })
  b <- condepe_geometry(refresh = TRUE)
  expect_equal(attr(b, "version"), "2025-v3")
  expect_equal(b$cd_municipio_ibge, a$cd_municipio_ibge)
  httr2::local_mocked_responses(function(req) stop("sem rede"))
  expect_equal(attr(condepe_geometry(), "version"), "2025-v3")
  expect_false(condepe_valid_manifest(list(versoes = list())))
})

test_that("condepe_add_geometry preserva a versão dos dados para a citação", {
  skip_if_not_installed("sf")
  local_cache()
  httr2::local_mocked_responses(servidor_malha())
  s <- condepe_series("sidra_populacao_estimada", "Pop", years = 2025)
  mp <- condepe_add_geometry(s, all = FALSE)
  expect_equal(attr(mp, "version"), "2026-11-05_171049")
  expect_equal(attr(mp, "geometry_version"), "2025-v3")
  expect_match(condepe_cite(mp), "2026-11-05_171049")
})

test_that("código fracionário e ano fora do intervalo dão erro", {
  expect_error(condepe_check_code(2611606.1), "code")
  expect_error(condepe_check_code(Inf), "code")
  expect_equal(condepe_check_code(c(2611606, 26)), c("2611606", "26"))
  withr::with_options(list(digits = 3), expect_equal(condepe_check_code(2611606), "2611606"))
  expect_error(condepe_check_years(Inf), "years")
  expect_error(condepe_check_years(2^31), "years")
  expect_equal(condepe_check_years(c(2024, 2025)), 2024:2025)
})

test_that("referência sem a lista de colunas é lida; sem Parquet, avisa", {
  skip_if_not_installed("sf")
  local_cache()
  gp <- rodovias_teste()
  sha <- paste(unclass(openssl::sha256(gp)), collapse = "")
  cat_json <- charToRaw(jsonlite::toJSON(list(
    versao = "2026-11-05_171049", fontes = list(),
    referencias = list(
      list(id = "antiga", arquivos = list(list(caminho = "referencia/antiga.parquet", formato = "parquet", sha256 = sha))),
      list(id = "so_csv", colunas = list(list(nome = "a")), arquivos = list(list(caminho = "referencia/so.csv", formato = "csv", sha256 = "x")))
    )
  ), auto_unbox = TRUE))
  httr2::local_mocked_responses(function(req) {
    httr2::response(status_code = 200L, body = if (grepl("catalogo", req$url)) cat_json else gp)
  })
  expect_true(is.na(condepe_references()$geometria[[1]]))
  expect_s3_class(condepe_layer("antiga"), "sf")
  expect_warning(expect_null(condepe_reference("so_csv")), class = "condepe_warning_format")
})

test_that("argumentos liga/desliga malformados dão erro", {
  expect_error(condepe_catalog(refresh = "TRUE"), "refresh")
  expect_error(condepe_regions(offline = 1), "offline")
  expect_error(condepe_regions(refresh = NA), "refresh")
  skip_if_not_installed("sf")
  expect_error(condepe_geometry(noronha = NA), "noronha")
})
