# Cache que não apaga o que não é do pacote, argumentos conferidos, citação
# sem versão inventada, referências sem geometria e malha sem rede.

sem_rede <- function(req) stop("sem rede")

test_that("a limpeza automática não toca no que não é do pacote", {
  local_cache()
  dir <- condepe_cache_dir()
  dir.create(file.path(dir, "relatorio"), recursive = TRUE)
  writeLines("x", file.path(dir, "relatorio", "notas.txt"))
  dir.create(file.path(dir, "2020-01-01_000000"))  # parece versão, mas não foi o pacote que criou
  httr2::local_mocked_responses(servidor())
  condepe_data("sidra_populacao_estimada")
  expect_true(file.exists(file.path(dir, "relatorio", "notas.txt")))
  expect_true(dir.exists(file.path(dir, "2020-01-01_000000")))
  expect_setequal(condepe_cache_registry(), c("catalogo.json", "2026-11-05_171049"))
})

test_that("versão superada registrada é apagada; a limpeza total fica no registro", {
  local_cache()
  dir <- condepe_cache_dir()
  dir.create(file.path(dir, "relatorio"), recursive = TRUE)
  writeLines("x", file.path(dir, "relatorio", "notas.txt"))
  condepe_cache_register("2026-10-01_000000")  # cria e registra a pasta
  httr2::local_mocked_responses(servidor())
  condepe_data("sidra_populacao_estimada")
  expect_false(dir.exists(file.path(dir, "2026-10-01_000000")))
  expect_false("2026-10-01_000000" %in% condepe_cache_registry())
  condepe_cache_clear()
  expect_true(file.exists(file.path(dir, "relatorio", "notas.txt")))
  expect_false(file.exists(file.path(dir, "catalogo.json")))
  expect_false(dir.exists(file.path(dir, "2026-11-05_171049")))
  expect_null(condepe_cache_registry())
})

test_that("condepe_cache_clear() não apaga pasta sem o registro", {
  local_cache()
  dir <- condepe_cache_dir()
  dir.create(file.path(dir, "relatorio"), recursive = TRUE)
  writeLines("x", file.path(dir, "relatorio", "notas.txt"))
  expect_warning(condepe_cache_clear(), class = "condepe_warning_cache")
  expect_true(file.exists(file.path(dir, "relatorio", "notas.txt")))
})

test_that("cache da 0.1.1 (sem registro) é reaproveitado sem novo download", {
  local_cache()
  chamadas <- new.env()
  httr2::local_mocked_responses(servidor(chamadas = chamadas))
  condepe_data("sidra_populacao_estimada")
  unlink(file.path(condepe_cache_dir(), ".condepe-cache"))  # como a 0.1.1 deixava
  n <- chamadas$n
  expect_equal(nrow(condepe_data("sidra_populacao_estimada")), 4L)
  expect_equal(chamadas$n, n)
  # numa pasta escolhida pelo usuário, a pasta que já existia não vira do
  # pacote: é usada, mas não registrada; o catálogo, que o pacote regrava, sim
  expect_equal(condepe_cache_registry(), "catalogo.json")
  condepe_cache_clear()
  expect_false(file.exists(file.path(condepe_cache_dir(), "catalogo.json")))
  expect_true(dir.exists(file.path(condepe_cache_dir(), "2026-11-05_171049")))
})

test_that("catalogo.json corrompido é descartado e baixado de novo", {
  local_cache()
  httr2::local_mocked_responses(servidor())
  condepe_catalog()
  writeLines("{corrupt json", file.path(condepe_cache_dir(), "catalogo.json"))
  expect_equal(nrow(condepe_catalog()), 1L)
  # sem rede e com o cache corrompido: falha graciosa, não erro de JSON
  writeLines("{corrupt json", file.path(condepe_cache_dir(), "catalogo.json"))
  httr2::local_mocked_responses(servidor(ativos = character()))
  expect_warning(cat <- condepe_catalog(), class = "condepe_error_http")
  expect_equal(nrow(cat), 0L)
})

test_that("caminho com .. ou absoluto é recusado antes de qualquer escrita", {
  local_cache()
  chamadas <- new.env()
  httr2::local_mocked_responses(servidor(chamadas = chamadas))
  ruins <- list(
    c("../fora.parquet", "v1"), c("a/../../fora.parquet", "v1"), c("/etc/fora", "v1"),
    c("a\\..\\fora", "v1"), c("C:/fora", "v1"), c("a//b", "v1"), c("", "v1"),
    c("a/b.parquet", ".."), c("a/b.parquet", "v/1"), c("a/b.parquet", "")
  )
  for (r in ruins) {
    expect_error(condepe_cached_file(r[[1]], "x", r[[2]]), class = "condepe_error_integrity")
  }
  expect_equal(chamadas$n, 0L)  # nem requisição houve
  expect_length(list.files(condepe_cache_dir(), all.files = TRUE, no.. = TRUE), 0L)
  expect_equal(condepe_safe_rel("referencia/regioes.parquet"), "referencia/regioes.parquet")
})

test_that("condepe_series confere indicator, code e years antes de baixar", {
  local_cache()
  chamadas <- new.env()
  httr2::local_mocked_responses(servidor(chamadas = chamadas))
  s <- function(...) condepe_series("sidra_populacao_estimada", ...)
  expect_error(s(character(0)), "indicator")
  expect_error(s(NA_character_), "indicator")
  expect_error(s(""), "indicator")
  expect_error(s("Pop", code = "261160"), "code")
  expect_error(s("Pop", code = "Recife"), "code")
  expect_error(s("Pop", code = NA), "code")
  expect_error(s("Pop", years = 2024.9), "years")
  expect_error(s("Pop", years = "2024"), "years")
  expect_equal(chamadas$n, 0L)
  expect_equal(s("Pop", code = 2611606, years = 2025)$valor, 1588376)
  expect_equal(nrow(s("Pop", code = "26")), 1L)
  # filtro válido sem observação: aviso, visível também em script
  expect_warning(out <- s("Pop", code = "2611606", years = 1990L), class = "condepe_warning_empty")
  expect_equal(nrow(out), 0L)
})

test_that("condepe_layer confere o id e recusa referência sem geometria sem baixar", {
  skip_if_not_installed("sf")
  local_cache()
  chamadas <- new.env()
  httr2::local_mocked_responses(servidor(rodovias = rodovias_teste(), chamadas = chamadas))
  expect_error(condepe_layer(""), "id")
  expect_error(condepe_layer(NA_character_), "id")
  expect_error(condepe_layer(c("rodovias", "reservatorios")), "id")
  expect_equal(chamadas$n, 0L)
  condepe_catalog()
  n <- chamadas$n
  expect_error(condepe_layer("cbo2002"), class = "condepe_error_no_geometry")
  expect_equal(chamadas$n, n)
})

test_that("as referências podem ser listadas e as tabelas sem geometria, lidas", {
  skip_if_not_installed("sf")  # o fixture das camadas é montado com o sf
  local_cache()
  httr2::local_mocked_responses(servidor(rodovias = rodovias_teste()))
  refs <- condepe_references()
  expect_s3_class(refs, "tbl_df")
  expect_equal(refs$id, c("rodovias", "reservatorios", "cbo2002"))
  expect_equal(refs$geometria, c(TRUE, TRUE, FALSE))
  expect_equal(refs$formatos[[3]], "parquet, csv")
  expect_equal(attr(refs, "version"), "2026-11-05_171049")
  cbo <- condepe_reference("cbo2002")
  expect_s3_class(cbo, "tbl_df")
  expect_equal(nrow(cbo), 4L)
  expect_equal(attr(cbo, "version"), "2026-11-05_171049")
  expect_false("geom" %in% names(condepe_reference("rodovias")))
  expect_error(condepe_reference("nao_existe"), "desconhecida")
  expect_error(condepe_reference(""), "id")
})

test_that("condepe_cite não inventa a versão, recusa NA e não consulta à toa", {
  local_cache()
  httr2::local_mocked_responses(servidor())
  df <- condepe_data("sidra_populacao_estimada")
  sem <- as.data.frame(df)
  attr(sem, "version") <- NULL
  expect_warning(cit <- condepe_cite(sem), class = "condepe_warning_version")
  expect_match(cit, "vers\u00e3o n\u00e3o registrada")
  expect_no_match(cit, "2026-11-05_171049")
  expect_match(condepe_cite(df, version = c("v1", "v2")), "vers\u00f5es v1 e v2")
  expect_error(
    condepe_cite(data.frame(id_fonte = NA_character_, fonte_original = NA_character_)),
    "id_fonte"
  )
  expect_error(condepe_cite(df, version = NA_character_), "version")
  httr2::local_mocked_responses(sem_rede)
  expect_length(condepe_cite(character(0)), 0L)
  expect_match(condepe_cite(df), "2026-11-05_171049")  # data frame não precisa de rede
})

test_that("a malha em cache funciona sem rede", {
  skip_if_not_installed("sf")
  local_cache()
  httr2::local_mocked_responses(servidor_malha())
  m <- condepe_geometry()
  # manifesto recente: nem tenta a rede
  httr2::local_mocked_responses(sem_rede)
  expect_equal(condepe_geometry()$cd_municipio_ibge, m$cd_municipio_ibge)
  # manifesto vencido e sem rede: vale o que está em disco, sem aviso
  withr::local_options(condepe.catalog_max_age = 0)
  expect_no_warning(off <- condepe_geometry())
  expect_equal(off$cd_municipio_ibge, m$cd_municipio_ibge)
  expect_equal(attr(off, "version"), "2025-v3")
  expect_no_warning(condepe_geometry(refresh = TRUE))
  expect_true("malha" %in% condepe_cache_registry())
})

test_that("sem rede e sem malha em cache: aviso e NULL", {
  skip_if_not_installed("sf")
  local_cache()
  httr2::local_mocked_responses(sem_rede)
  expect_warning(expect_null(condepe_geometry()), class = "condepe_error_http")
})

test_that("a malha do IBGE só entra no cache se trouxer os 185 municípios", {
  expect_error(condepe_check_ibge_mesh(charToRaw("<html>erro</html>")), class = "condepe_error_integrity")
  expect_error(condepe_check_ibge_mesh(geojson_teste()), class = "condepe_error_integrity")
  colecao <- function(cods, geometria = TRUE) {
    quadrado <- list(type = "Polygon", coordinates = list(list(c(0, 0), c(1, 0), c(1, 1), c(0, 0))))
    feicoes <- lapply(cods, function(cod) {
      list(type = "Feature", properties = list(codarea = cod), geometry = if (geometria) quadrado)
    })
    charToRaw(jsonlite::toJSON(list(type = "FeatureCollection", features = feicoes), auto_unbox = TRUE, null = "null"))
  }
  cods <- condepe_regions(offline = TRUE)$cd_municipio_ibge
  expect_true(condepe_check_ibge_mesh(colecao(cods)))
  # 185 códigos inventados, ou os certos sem geometria, não passam
  expect_error(condepe_check_ibge_mesh(colecao(sprintf("26%05d", 1:185))), class = "condepe_error_integrity")
  expect_error(condepe_check_ibge_mesh(colecao(cods, geometria = FALSE)), class = "condepe_error_integrity")
  expect_error(condepe_check_ibge_mesh(colecao(cods[-1])), class = "condepe_error_integrity")
})

test_that("refresh chega à tabela de regiões na dissolução", {
  skip_if_not_installed("sf")
  local_cache()
  chamadas <- new.env()
  mock <- servidor_malha()
  vistos <- character()
  httr2::local_mocked_responses(function(req) {
    vistos <<- c(vistos, req$url)
    mock(req)
  })
  condepe_geometry("rd")
  vistos <- character()
  condepe_geometry("rd", refresh = TRUE)
  expect_true(any(grepl("catalogo\\.json$", vistos)))
})

test_that("condepe_health_facilities filtra por município, hospital e situação", {
  local_cache()
  df <- data.frame(
    cnes = c("0000001", "0000002", "0000003", "0000004"),
    cd_municipio_ibge = c("2611606", "2611606", "2604106", "2604106"),
    hospital = c(TRUE, FALSE, TRUE, TRUE),
    ativo = c(TRUE, TRUE, TRUE, FALSE)
  )
  f <- withr::local_tempfile(fileext = ".parquet")
  nanoparquet::write_parquet(df, f)
  raw <- readBin(f, "raw", file.size(f))
  catalogo <- function(com) {
    cat <- catalogo_teste(parquet_teste())
    if (com) {
      cat$referencias <- list(list(
        id = "estabelecimentos_saude", colunas = list(list(nome = "cnes")),
        arquivos = list(list(
          caminho = "referencia/estabelecimentos_saude.parquet", formato = "parquet",
          sha256 = paste(unclass(openssl::sha256(raw)), collapse = "")
        ))
      ))
    }
    charToRaw(jsonlite::toJSON(cat, auto_unbox = TRUE))
  }
  mock <- function(com) {
    function(req) {
      corpo <- if (grepl("catalogo\\.json$", req$url)) catalogo(com) else raw
      httr2::response(status_code = 200L, body = corpo)
    }
  }
  httr2::local_mocked_responses(mock(TRUE))
  todos <- condepe_health_facilities()
  expect_s3_class(todos, "tbl_df")
  expect_equal(todos$cnes, c("0000001", "0000002", "0000003"))
  expect_equal(attr(todos, "version"), "2026-11-05_171049")
  expect_equal(nrow(condepe_health_facilities(active = FALSE)), 4L)
  expect_equal(condepe_health_facilities(hospitals = TRUE)$cnes, c("0000001", "0000003"))
  expect_equal(condepe_health_facilities(code = "2604106")$cnes, "0000003")
  expect_warning(vazio <- condepe_health_facilities(code = "2600054"), class = "condepe_warning_empty")
  expect_equal(nrow(vazio), 0L)
  expect_error(condepe_health_facilities(hospitals = "sim"), "hospitals")
  expect_error(condepe_health_facilities(code = "261160"), "code")

  local_cache()
  httr2::local_mocked_responses(mock(FALSE))
  expect_error(condepe_health_facilities(), class = "condepe_error_no_reference")
})

test_that("condepe_add_labels liga o nome de exibição por fonte e indicador", {
  local_cache()
  dados <- parquet_teste()
  ref <- data.frame(
    id_fonte = c("sidra_populacao_estimada", "outra_fonte"),
    indicador_base = c("Pop", "Pop"),
    nome = c("Popula\u00e7\u00e3o residente estimada", "Outro nome"),
    codigo = c("93", NA),
    medida = c("Popula\u00e7\u00e3o", NA),
    assunto = c("Estimativas", NA),
    grupo = NA_character_,
    chave_serie = c("pop", NA)
  )
  f <- withr::local_tempfile(fileext = ".parquet")
  nanoparquet::write_parquet(ref, f)
  raw <- readBin(f, "raw", file.size(f))
  cat <- catalogo_teste(dados)
  cat$referencias <- list(list(
    id = "indicadores", colunas = list(list(nome = "indicador_base")),
    arquivos = list(list(
      caminho = "referencia/indicadores.parquet", formato = "parquet",
      sha256 = paste(unclass(openssl::sha256(raw)), collapse = "")
    ))
  ))
  corpo_catalogo <- charToRaw(jsonlite::toJSON(cat, auto_unbox = TRUE))
  httr2::local_mocked_responses(function(req) {
    corpo <- if (grepl("catalogo\\.json$", req$url)) {
      corpo_catalogo
    } else if (grepl("indicadores\\.parquet$", req$url)) {
      raw
    } else {
      dados
    }
    httr2::response(status_code = 200L, body = corpo)
  })
  df <- condepe_data("sidra_populacao_estimada")
  out <- condepe_add_labels(df)
  expect_equal(nrow(out), nrow(df))
  expect_equal(unique(out$nome), "Popula\u00e7\u00e3o residente estimada")
  expect_equal(unique(out$assunto_indicador), "Estimativas")
  expect_equal(unique(out$assunto), "Demografia") # a coluna da fonte não é trocada
  expect_equal(attr(out, "version"), "2026-11-05_171049")
  ind <- condepe_indicators("sidra_populacao_estimada")
  expect_equal(condepe_add_labels(ind, source = "sidra_populacao_estimada")$codigo, "93")
  fora <- ind
  fora$indicador_base <- "N\u00e3o existe"
  expect_equal(condepe_add_labels(fora, source = "x")$nome, "N\u00e3o existe")
  expect_error(condepe_add_labels(ind), "source")
  expect_error(condepe_add_labels(out), "already")
  expect_error(condepe_add_labels(data.frame(x = 1)), "indicador_base")
})
