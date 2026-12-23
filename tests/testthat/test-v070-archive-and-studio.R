# Tests for v0.7.0 FAIR archival deposit exports, hardened build context staging,
# GitHub Actions verification workflow generator, and bslib/Shiny Capsule Studio

test_that("export_zenodo_metadata generates valid .zenodo.json with creators, digests, and sanitized remotes", {
  td <- withr::local_tempdir()
  writeLines(c("library(jsonlite)", "x <- 1:5"), file.path(td, "run.R"))
  writeLines(c(
    "Package: democap",
    "Title: Demo Capsule",
    "Version: 0.1.0",
    "Authors@R: person('Marcus', 'Harris', role = c('aut', 'cre'))",
    "Description: Demo.",
    "License: MIT"
  ), file.path(td, "DESCRIPTION"))

  mf <- create_capsule_manifest(td, entrypoint = "run.R", seed = 7L)
  mf$project$git$commit <- "abc1234567890"
  mf$project$git$remote <- "https://ghp_SECRETTOKEN@github.com/org/repo.git"

  # 1. Auto-detected creators from DESCRIPTION + written .zenodo.json
  out_path <- file.path(td, ".zenodo.json")
  z1 <- export_zenodo_metadata(
    td,
    manifest = mf,
    keywords = c("biostatistics", "Bayesian"),
    output = out_path
  )
  expect_s3_class(z1, "rcapsule_zenodo")
  expect_true(file.exists(out_path))
  parsed <- jsonlite::read_json(out_path, simplifyVector = FALSE)
  expect_identical(parsed$upload_type, "software")
  expect_identical(parsed$license, "MIT")
  expect_identical(parsed$version, mf$capsule_id)
  expect_identical(parsed$creators[[1L]]$name, "Harris, Marcus")
  expect_true(all(c("R", "reproducibility", "rcapsule", "biostatistics", "Bayesian") %in% unlist(parsed$keywords)))
  expect_match(parsed$notes, mf$integrity$content_digest, fixed = TRUE)
  expect_match(parsed$notes, mf$environment$r_version, fixed = TRUE)
  expect_identical(parsed$related_identifiers[[1L]]$identifier, "https://github.com/org/repo.git")
  expect_false(grepl("ghp_SECRETTOKEN", z1$json, fixed = TRUE))
  expect_true(nzchar(as.character(z1)))
  expect_invisible(suppressMessages(print(z1)))

  # 2. Person object with ORCID, character vector creators, and list creators
  p_orcid <- utils::person("Ada", "Lovelace", comment = c(ORCID = "0000-0001-2345-6789"))
  z_person <- export_zenodo_metadata(td, manifest = mf, title = "Custom Study", creators = p_orcid)
  expect_identical(z_person$metadata$creators[[1L]]$name, "Lovelace, Ada")
  expect_identical(z_person$metadata$creators[[1L]]$orcid, "0000-0001-2345-6789")

  z_chr <- export_zenodo_metadata(td, manifest = mf, creators = c("Doe, Jane", "Smith, John"))
  expect_equal(length(z_chr$metadata$creators), 2L)

  z_list <- export_zenodo_metadata(
    td,
    manifest = mf,
    creators = list(list(name = "Harris, Marcus", affiliation = "UConn", orcid = "0000-0002-0000-0001"))
  )
  expect_identical(z_list$metadata$creators[[1L]]$affiliation, "UConn")

  # 3. Glue-injection safety in print.rcapsule_zenodo()
  withr::local_options(list(rcapsule_qa_fired = NULL))
  z_glue <- export_zenodo_metadata(td, manifest = mf, title = '{options(rcapsule_qa_fired = "zen")}')
  capture.output(suppressMessages(print(z_glue)))
  expect_null(getOption("rcapsule_qa_fired"))

  # 4. Input guards
  expect_error(export_zenodo_metadata(td, manifest = mf, title = ""), "non-empty")
  expect_error(export_zenodo_metadata(td, manifest = mf, license = ""), "non-empty")
  expect_error(export_zenodo_metadata(td, manifest = mf, keywords = 123), "character")
  expect_error(export_zenodo_metadata(td, manifest = mf, creators = character()), "at least one")
  expect_error(export_zenodo_metadata(td, manifest = mf, creators = list(list(affiliation = "X"))), "name")
  expect_error(export_zenodo_metadata(td, manifest = list()), "rcapsule_manifest")
})

test_that("export_rocrate and validate_rocrate generate and verify standards-compliant W3C RO-Crate 1.1 graphs", {
  dir <- make_runnable_pipeline_fixture(seed = 42L)
  compile_dockerfile(dir, output = file.path(dir, "Dockerfile"))
  mf <- create_capsule_manifest(
    dir,
    inputs = "data/input.csv",
    outputs = c("results/summary.csv", "results/metrics.json"),
    containers = "Dockerfile",
    seed = 42L,
    output = file.path(dir, "capsule.json")
  )
  sbom_file <- file.path(dir, "sbom.cdx.json")
  sbom <- export_sbom(dir, manifest = mf, output = sbom_file)
  ver <- verify_capsule(mf, path = dir, runner = "sandbox")

  roc_file <- file.path(dir, "ro-crate-metadata.json")
  roc <- export_rocrate(dir, manifest = mf, sbom = sbom, verification = ver, output = roc_file)
  expect_s3_class(roc, "rcapsule_rocrate")
  expect_true(file.exists(roc_file))
  expect_identical(roc$spec_version, "1.1")
  expect_gte(roc$n_parts, 5L)
  expect_true(nzchar(as.character(roc)))
  expect_invisible(suppressMessages(print(roc)))

  # Validate from S3 object, file path, and parsed list
  val_obj <- validate_rocrate(roc)
  expect_s3_class(val_obj, "rcapsule_rocrate_validation")
  expect_true(val_obj$valid)
  expect_identical(val_obj$n_errors, 0L)
  expect_invisible(suppressMessages(print(val_obj)))

  val_file <- validate_rocrate(roc_file)
  expect_true(val_file$valid)

  # Also works when sbom is passed as file path and manifest is auto-discovered
  roc_auto <- export_rocrate(dir, sbom = sbom_file)
  expect_true(validate_rocrate(roc_auto)$valid)

  # Check AssessAction and SBOM links exist in @graph
  ids <- vapply(roc$crate[["@graph"]], function(n) n[["@id"]], character(1L))
  expect_true(all(c("ro-crate-metadata.json", "./", "data/input.csv", "run.R", "Dockerfile", "results/summary.csv", "capsule.json", "sbom.cdx.json", "#rcapsule-software") %in% ids))
  expect_true(any(grepl("^#verification-", ids)))

  # Negative validation checks covering ROC001 through ROC009 (including atomic arrays & glue safety)
  bad_crate <- list(
    `@context` = "https://example.org/wrong-context",
    `@graph` = list(
      "not_a_list",
      list(`@id` = "ro-crate-metadata.json", `@type` = "Thing", conformsTo = list(`@id` = "https://bad"), about = list(`@id` = "./")),
      list(
        `@id` = "./",
        `@type` = "Thing",
        name = "",
        description = "",
        datePublished = "2026-01-01\n",
        hasPart = list("atomic_part", list(`@id` = "missing_part.csv"))
      ),
      list(`@id` = "./", `@type` = "Dataset"),
      list(`@id` = "#act", `@type` = "AssessAction", instrument = list(`@id` = "#missing_tool"))
    )
  )
  val_bad <- validate_rocrate(bad_crate)
  expect_false(val_bad$valid)
  expect_true(all(c("ROC001", "ROC002", "ROC003", "ROC004", "ROC005", "ROC006", "ROC007", "ROC008", "ROC009") %in% val_bad$issues$rule))

  # Glue injection guard on print.rcapsule_rocrate_validation()
  withr::local_options(list(rcapsule_qa_fired = NULL))
  bad_glue <- roc$crate
  bad_glue[["@graph"]][[2L]]$hasPart <- list(list(`@id` = '{options(rcapsule_qa_fired = "roc")}'))
  capture.output(suppressMessages(print(validate_rocrate(bad_glue))))
  expect_null(getOption("rcapsule_qa_fired"))

  # Input guards
  expect_error(export_rocrate(dir, verification = list()), "rcapsule_verification")
  expect_error(export_rocrate(dir, sbom = "does_not_exist.json"), "rcapsule_sbom")
  expect_error(validate_rocrate(file.path(dir, "nope.json")), "does not exist")
  expect_error(validate_rocrate(123), "rcapsule_rocrate")
})

test_that("stage_build_context scrubs secrets, writes hardened .dockerignore, and refuses explicit secrets or escapes", {
  parent <- withr::local_tempdir()
  src <- file.path(parent, "proj")
  outside <- file.path(parent, "outside")
  dir.create(src)
  dir.create(file.path(src, ".git"))
  dir.create(file.path(src, "R"))
  dir.create(outside)

  writeLines("x <- 1", file.path(src, "run.R"))
  writeLines("helper <- function() 2", file.path(src, "R", "helper.R"))
  writeLines("OPENAI_API_KEY=sk-secret", file.path(src, ".env"))
  writeLines("DB_PASS=secret", file.path(src, ".env.local"))
  writeLines("GITHUB_TOKEN=ghp_123", file.path(src, ".Renviron"))
  writeLines("-----BEGIN PRIVATE KEY-----", file.path(src, "tls.pem"))
  writeLines("secret-key", file.path(src, "signing.key"))
  writeLines("ssh-rsa-private", file.path(src, "id_rsa"))
  writeLines("machine api login a password b", file.path(src, ".netrc"))
  writeLines('Sys.setenv(OPENAI_API_KEY = "sk-123456789")', file.path(src, ".Rprofile"))
  writeLines(c(
    '[remote "origin"]',
    "\turl = https://ghp_EMBEDDEDTOKEN@github.com/org/repo.git"
  ), file.path(src, ".git", "config"))

  secret_outside <- file.path(outside, "host_secret.txt")
  writeLines("TOP_SECRET", secret_outside)
  sym_path <- file.path(src, "escape.txt")
  has_sym <- tryCatch({
    fs::link_create(secret_outside, sym_path)
    TRUE
  }, error = function(e) FALSE)

  # 1. Automatic directory staging scrubs all secrets & external symlinks and writes .dockerignore
  dst <- file.path(parent, "staged_ctx")
  ctx <- stage_build_context(src, out_dir = dst)
  expect_s3_class(ctx, "rcapsule_build_context")
  expect_true(all(c("run.R", "R/helper.R", ".dockerignore") %in% ctx$staged_files))
  expect_false(any(c(".env", ".env.local", ".Renviron", "tls.pem", "signing.key", "id_rsa", ".netrc", ".Rprofile", ".git/config", "escape.txt") %in% ctx$staged_files))
  expect_true(all(c(".env", ".env.local", ".Renviron", "tls.pem", "signing.key", "id_rsa", ".netrc", ".Rprofile", ".git/config") %in% ctx$excluded_secrets))
  if (isTRUE(has_sym)) {
    expect_true("escape.txt" %in% ctx$excluded_symlinks)
  }
  expect_true(file.exists(ctx$dockerignore_path))
  di_lines <- readLines(ctx$dockerignore_path)
  expect_true(all(c(".env", ".Renviron", "*.pem", "*.key", "id_rsa*", ".git") %in% di_lines))
  expect_equal(length(ctx$sha256_manifest), ctx$n_staged)
  expect_invisible(suppressMessages(print(ctx)))

  # 2. overwrite = FALSE refuses existing non-empty out_dir; overwrite = TRUE replaces it
  expect_error(stage_build_context(src, out_dir = dst, overwrite = FALSE), "already exists")
  ctx_ov <- stage_build_context(src, out_dir = dst, include = c("run.R", "R"), overwrite = TRUE)
  expect_true(all(c("run.R", "R/helper.R", ".dockerignore") %in% ctx_ov$staged_files))

  # 3. Explicit include refuses secrets, .git/config with token, .Rprofile secret, traversal, and external symlinks
  dst_bad <- file.path(parent, "staged_bad")
  expect_error(stage_build_context(src, out_dir = dst_bad, include = ".env", overwrite = TRUE), "secret/credential")
  expect_error(stage_build_context(src, out_dir = dst_bad, include = "tls.pem", overwrite = TRUE), "secret/credential")
  expect_error(stage_build_context(src, out_dir = dst_bad, include = "id_rsa", overwrite = TRUE), "secret/credential")
  expect_error(stage_build_context(src, out_dir = dst_bad, include = ".git/config", overwrite = TRUE), "embedded credentials")
  expect_error(stage_build_context(src, out_dir = dst_bad, include = ".Rprofile", overwrite = TRUE), "hardcoded secrets")
  expect_error(stage_build_context(src, out_dir = dst_bad, include = "../outside/host_secret.txt", overwrite = TRUE), "Path traversal")
  if (isTRUE(has_sym)) {
    expect_error(stage_build_context(src, out_dir = dst_bad, include = "escape.txt", overwrite = TRUE), "escapes project root")
  }

  # 4. Same-directory guard and nested out_dir safety (no infinite recursion)
  expect_error(stage_build_context(src, out_dir = src), "cannot be the same directory")
  nested_dst <- file.path(src, "_build_ctx")
  ctx_nested <- stage_build_context(src, out_dir = nested_dst)
  expect_false(any(grepl("^_build_ctx", ctx_nested$staged_files)))
})

test_that("use_rcapsule_github_action writes valid hardened CI workflow YAML with overwrite and path guards", {
  td <- withr::local_tempdir()
  writeLines("x <- 1", file.path(td, "run.R"))

  wf <- use_rcapsule_github_action(td, entrypoint = "run.R")
  expect_s3_class(wf, "rcapsule_github_action")
  expect_true(file.exists(wf$path))
  expect_identical(wf$entrypoint, "run.R")
  expect_true(nzchar(as.character(wf)))
  expect_invisible(suppressMessages(print(wf)))

  parsed <- yaml::yaml.load(wf$content, eval.expr = FALSE)
  expect_identical(parsed$name, "rcapsule-verify")
  expect_identical(parsed$permissions$contents, "read")
  expect_identical(parsed$jobs$`verify-capsule`$env$RCAPSULE_ENTRYPOINT, "run.R")
  expect_match(wf$content, "actions/checkout@v4", fixed = TRUE)
  expect_match(wf$content, "persist-credentials: false", fixed = TRUE)
  expect_match(wf$content, "r-lib/actions/setup-r@v2", fixed = TRUE)
  expect_match(wf$content, "actions/upload-artifact@v4", fixed = TRUE)
  expect_match(wf$content, "capsule_certificate.html", fixed = TRUE)
  expect_match(wf$content, "sbom.cdx.json", fixed = TRUE)

  # Overwrite guard and entrypoint injection guard
  expect_error(use_rcapsule_github_action(td), "already exists")
  wf2 <- use_rcapsule_github_action(td, entrypoint = NULL, overwrite = TRUE)
  expect_null(wf2$entrypoint)
  expect_error(use_rcapsule_github_action(td, entrypoint = "../evil.R", overwrite = TRUE), "Invalid|traversal")
})

test_that("rcapsule_app and run_rcapsule_app construct non-blocking shiny.appobj and drive all 4 Studio tabs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")

  # 1. Non-blocking construction checks
  app <- rcapsule_app()
  expect_s3_class(app, "shiny.appobj")

  app_nb <- run_rcapsule_app(launch = FALSE)
  expect_s3_class(app_nb, "shiny.appobj")

  expect_error(run_rcapsule_app(launch = NA), "logical value")
  expect_error(run_rcapsule_app(launch = "yes"), "logical value")
  expect_error(rcapsule_app(project_dir = file.path(tempdir(), "nonexistent_rcapsule_dir_xyz")), "does not exist")

  # Standalone inst/shiny/app/app.R exists
  app_file <- system.file("shiny", "app", "app.R", package = "rcapsule")
  if (!nzchar(app_file)) {
    app_file <- testthat::test_path("..", "..", "inst", "shiny", "app", "app.R")
  }
  expect_true(file.exists(app_file))

  # 2. Headless Shiny server reactive integration across all 4 tabs
  custom_proj <- withr::local_tempdir()
  writeLines(c("library(jsonlite)", "cat('ok\\n')"), file.path(custom_proj, "run.R"))

  shiny::testServer(rcapsule_studio_server(), {
    session$setInputs(
      source_mode = "demo",
      custom_path = "",
      target_platform = "linux/amd64",
      use_ppm = TRUE,
      verify_seed = 2026L
    )

    # Tab 1: Scan & Lint
    sc <- scan_res()
    expect_s3_class(sc, "rcapsule_scan")
    expect_true("jsonlite" %in% sc$packages$package)
    expect_true(isTRUE(sc$toolchains$cmdstan$detected))
    expect_true(isTRUE(sc$toolchains$python$detected))

    # Tab 2: Multi-Target Recipes
    rec <- recipes_res()
    expect_true(rec$lint_df$passed)
    expect_true(rec$lint_dc$passed)
    expect_true(rec$lint_ap$passed)
    expect_match(rec$dockerfile$content, "--platform=linux/amd64", fixed = TRUE)
    expect_true(nzchar(output$dockerfile_preview$html))
    expect_true(nzchar(output$compose_preview$html))
    expect_true(nzchar(output$apptainer_preview$html))

    # Tab 3: Live Sandbox Verification
    session$setInputs(run_verify = 1L)
    vs <- verify_state_rv()
    expect_false(is.null(vs))
    expect_true(vs$verification$passed)
    expect_identical(vs$verification$status, "verified_exact")
    expect_true(nzchar(vs$certificate$html))
    expect_true(nzchar(output$verify_kpis$html))
    expect_true(nzchar(output$verify_cert_preview$html))

    # Tab 4: SBOM & FAIR Archive
    fr <- fair_res()
    expect_true(fr$sbom_val$valid)
    expect_true(fr$rocrate_val$valid)
    expect_match(fr$zenodo$json, "reproducibility", fixed = TRUE)
    expect_match(fr$gha$content, "rcapsule-verify", fixed = TRUE)
    expect_true(nzchar(output$sbom_valid_badge$html))
    expect_true(nzchar(output$rocrate_valid_badge$html))
    expect_true(nzchar(output$zenodo_preview$html))
    expect_true(nzchar(output$gha_preview$html))

    # Switching to custom directory works cleanly
    session$setInputs(source_mode = "custom", custom_path = custom_proj, reload_project = 1L)
    expect_identical(scan_res()$project_name, basename(custom_proj))
  })
})
