# Interactive bslib/Shiny Reproducibility Capsule Studio

# Create a self-contained demo study project inside a temporary directory
create_studio_demo_project <- function(dir = tempfile("rcapsule_studio_demo_")) {
  fs::dir_create(file.path(dir, "data"))
  fs::dir_create(file.path(dir, "results"))

  cohort <- data.frame(
    subject_id = sprintf("S%02d", 1:12),
    arm = rep(c("control", "treatment"), each = 6L),
    biomarker = c(1.12, 1.34, 1.25, 1.41, 1.19, 1.28, 1.88, 2.04, 1.95, 2.11, 1.84, 2.02),
    stringsAsFactors = FALSE
  )
  utils::write.csv(cohort, file.path(dir, "data", "cohort.csv"), row.names = FALSE)

  run_lines <- c(
    "# Demo Biomarker Study Pipeline for rcapsule Studio",
    "library(jsonlite)",
    "dat <- read.csv('data/cohort.csv', stringsAsFactors = FALSE)",
    "ctrl <- dat$biomarker[dat$arm == 'control']",
    "trt <- dat$biomarker[dat$arm == 'treatment']",
    "boot_diff <- mean(replicate(200L, mean(sample(trt, replace = TRUE)) - mean(sample(ctrl, replace = TRUE))))",
    "summary_df <- data.frame(",
    "  metric = c('control_mean', 'treatment_mean', 'effect_diff', 'bootstrap_diff'),",
    "  value = round(c(mean(ctrl), mean(trt), mean(trt) - mean(ctrl), boot_diff), 6L),",
    "  stringsAsFactors = FALSE",
    ")",
    "dir.create('results', showWarnings = FALSE, recursive = TRUE)",
    "write.csv(summary_df, 'results/summary.csv', row.names = FALSE)",
    "jsonlite::write_json(",
    "  list(",
    "    n_subjects = nrow(dat),",
    "    control_mean = round(mean(ctrl), 6L),",
    "    treatment_mean = round(mean(trt), 6L),",
    "    effect_diff = round(mean(trt) - mean(ctrl), 6L),",
    "    bootstrap_diff = round(boot_diff, 6L)",
    "  ),",
    "  'results/metrics.json',",
    "  auto_unbox = TRUE,",
    "  pretty = TRUE",
    ")"
  )
  writeLines(run_lines, file.path(dir, "run.R"), useBytes = TRUE)

  # Include a Stan model and Python requirements to showcase multi-toolchain detection
  stan_lines <- c(
    "data {",
    "  int<lower=1> N;",
    "  vector[N] y;",
    "}",
    "parameters {",
    "  real mu;",
    "  real<lower=0> sigma;",
    "}",
    "model {",
    "  mu ~ normal(1.5, 1.0);",
    "  sigma ~ exponential(1.0);",
    "  y ~ normal(mu, sigma);",
    "}"
  )
  writeLines(stan_lines, file.path(dir, "model.stan"), useBytes = TRUE)
  writeLines(c("numpy==1.26.4", "scipy==1.13.0"), file.path(dir, "requirements.txt"), useBytes = TRUE)

  # Generate clean baseline outputs via isolated subprocess without touching parent RNG state
  callr::rscript(
    script = NULL,
    cmdargs = c("--no-environ", "--no-init-file", "-e", "set.seed(2026L); source('run.R')"),
    wd = dir,
    user_profile = FALSE,
    system_profile = FALSE,
    fail_on_status = TRUE,
    show = FALSE
  )

  as.character(fs::path_norm(dir))
}

# Build Emerald / Cyan / Deep-Teal zephyr bslib theme for rcapsule Studio
rcapsule_studio_theme <- function() {
  bslib::bs_theme(
    version = 5,
    bootswatch = "zephyr",
    primary = "#059669",
    secondary = "#0e7490",
    success = "#10b981",
    info = "#06b6d4",
    bg = "#f8fafc",
    fg = "#0f172a"
  )
}

# Build clean CSS supporting both Light and Dark modes without horizontal overflow
rcapsule_studio_css <- function() {
  paste(
    "html, body { max-width: 100%; overflow-x: hidden; }",
    ".navbar .container-fluid { max-width: 100%; flex-wrap: wrap; gap: 0.4rem; }",
    ".rcapsule-hero {",
    "  background: linear-gradient(120deg, #065f46 0%, #10b981 52%, #06b6d4 100%);",
    "  color: #ffffff;",
    "  border-radius: 14px;",
    "  padding: 1.35rem 1.6rem;",
    "  margin-bottom: 1.2rem;",
    "  box-shadow: 0 8px 24px rgba(6, 95, 70, 0.18);",
    "}",
    ".rcapsule-hero h2 { color: #ffffff; margin: 0 0 0.35rem 0; font-weight: 700; font-size: 1.55rem; }",
    ".rcapsule-hero p { color: rgba(255, 255, 255, 0.92); margin: 0; font-size: 0.95rem; }",
    ".rcapsule-code-box {",
    "  background: #0f172a;",
    "  color: #e2e8f0;",
    "  border-radius: 10px;",
    "  padding: 0.9rem 1rem;",
    "  font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;",
    "  font-size: 0.8rem;",
    "  line-height: 1.45;",
    "  max-height: 440px;",
    "  overflow: auto;",
    "  white-space: pre;",
    "  border: 1px solid rgba(16, 185, 129, 0.35);",
    "}",
    ".rcapsule-pill {",
    "  display: inline-block;",
    "  padding: 0.28rem 0.68rem;",
    "  border-radius: 999px;",
    "  font-size: 0.78rem;",
    "  font-weight: 600;",
    "  margin: 0.15rem 0.3rem 0.15rem 0;",
    "  background: rgba(16, 185, 129, 0.14);",
    "  color: #065f46;",
    "  border: 1px solid rgba(16, 185, 129, 0.35);",
    "}",
    ".rcapsule-pill-pass { background: rgba(16, 185, 129, 0.16); color: #065f46; border-color: #10b981; }",
    ".rcapsule-pill-fail { background: rgba(239, 68, 68, 0.16); color: #991b1b; border-color: #ef4444; }",
    "[data-bs-theme='dark'] .rcapsule-pill { background: rgba(16, 185, 129, 0.22); color: #6ee7b7; border-color: rgba(52, 211, 153, 0.45); }",
    "[data-bs-theme='dark'] .rcapsule-pill-pass { background: rgba(16, 185, 129, 0.22); color: #6ee7b7; border-color: #34d399; }",
    "[data-bs-theme='dark'] .rcapsule-pill-fail { background: rgba(239, 68, 68, 0.22); color: #fca5a5; border-color: #f87171; }",
    "[data-bs-theme='dark'] .rcapsule-code-box { background: #020617; color: #e2e8f0; border-color: rgba(6, 182, 212, 0.4); }",
    "[data-bs-theme='dark'] .card { border-color: rgba(148, 163, 184, 0.22); }",
    sep = "\n"
  )
}

# Client-side clipboard copy helper JS
rcapsule_studio_copy_js <- function() {
  paste(
    "function rcapsuleCopyPre(elemId, btnEl) {",
    "  var el = document.getElementById(elemId);",
    "  if (!el) return;",
    "  var txt = el.innerText || el.textContent || '';",
    "  if (navigator.clipboard && navigator.clipboard.writeText) {",
    "    navigator.clipboard.writeText(txt).then(function() {",
    "      if (btnEl) {",
    "        var orig = btnEl.innerText;",
    "        btnEl.innerText = 'Copied!';",
    "        setTimeout(function() { btnEl.innerText = orig; }, 1400);",
    "      }",
    "    });",
    "  }",
    "}",
    sep = "\n"
  )
}

# Build UI for rcapsule Studio
rcapsule_studio_ui <- function(initial_project_dir = NULL) {
  default_mode <- if (is.null(initial_project_dir)) "demo" else "custom"
  default_path <- initial_project_dir %||% ""

  bslib::page_navbar(
    title = shiny::tags$span(
      style = "font-weight: 700; letter-spacing: 0.01em;",
      "rcapsule Studio"
    ),
    window_title = "rcapsule Studio",
    theme = rcapsule_studio_theme(),
    fillable = FALSE,
    header = shiny::tagList(
      shiny::tags$head(
        shiny::tags$style(htmltools::HTML(rcapsule_studio_css())),
        shiny::tags$script(htmltools::HTML(rcapsule_studio_copy_js()))
      ),
      shiny::div(
        class = "container-fluid px-4 pt-3",
        shiny::div(
          class = "rcapsule-hero",
          shiny::tags$h2("Reproducibility Capsule Studio"),
          shiny::tags$p(
            "Scan R projects, audit multi-target Docker/Compose/Apptainer recipes, run isolated sandbox verification, and export CycloneDX 1.5 SBOM and FAIR RO-Crate / Zenodo archives."
          )
        ),
        bslib::card(
          fill = FALSE,
          class = "mb-3",
          bslib::card_body(
            fill = FALSE,
            bslib::layout_columns(
              col_widths = c(3, 6, 3),
              shiny::radioButtons(
                inputId = "source_mode",
                label = "Project Source",
                choices = c(
                  "Bundled Demo Study" = "demo",
                  "Custom Local Directory" = "custom"
                ),
                selected = default_mode,
                inline = TRUE
              ),
              shiny::textInput(
                inputId = "custom_path",
                label = "Local Project Directory (when Custom selected)",
                value = default_path,
                placeholder = "/path/to/your/r-project",
                width = "100%"
              ),
              shiny::div(
                style = "padding-top: 1.9rem;",
                shiny::actionButton(
                  inputId = "reload_project",
                  label = "Scan & Refresh",
                  class = "btn-primary w-100"
                )
              )
            ),
            shiny::uiOutput("active_project_banner")
          )
        )
      )
    ),
    bslib::nav_panel(
      title = "Project Scan & Container Lint",
      shiny::div(
        class = "container-fluid px-4 pb-4",
        bslib::layout_columns(
          col_widths = c(3, 3, 3, 3),
          shiny::uiOutput("kpi_project_type"),
          shiny::uiOutput("kpi_r_packages"),
          shiny::uiOutput("kpi_sysreqs"),
          shiny::uiOutput("kpi_toolchains")
        ),
        bslib::layout_columns(
          col_widths = c(6, 6),
          bslib::card(
            fill = FALSE,
            bslib::card_header("Detected Toolchains & Container Lint Scorecard"),
            bslib::card_body(
              fill = FALSE,
              shiny::tags$h6("Detected Scientific Toolchains", class = "fw-semibold"),
              shiny::uiOutput("toolchain_badges"),
              shiny::tags$hr(),
              shiny::tags$h6("Static Security & Reproducibility Lint Scorecard", class = "fw-semibold"),
              shiny::tableOutput("lint_scorecard_table")
            )
          ),
          bslib::card(
            fill = FALSE,
            bslib::card_header("Resolved OS System Libraries (apt sysreqs)"),
            bslib::card_body(
              fill = FALSE,
              shiny::tableOutput("sysreqs_table")
            )
          )
        ),
        bslib::card(
          fill = FALSE,
          class = "mt-3",
          bslib::card_header("Detected R Packages"),
          bslib::card_body(
            fill = FALSE,
            shiny::tableOutput("r_packages_table")
          )
        )
      )
    ),
    bslib::nav_panel(
      title = "Multi-Target Recipes",
      shiny::div(
        class = "container-fluid px-4 pb-4",
        bslib::card(
          fill = FALSE,
          class = "mb-3",
          bslib::card_body(
            fill = FALSE,
            bslib::layout_columns(
              col_widths = c(4, 4, 4),
              shiny::selectInput(
                inputId = "target_platform",
                label = "Target Container Platform",
                choices = c(
                  "Host default" = "default",
                  "linux/amd64" = "linux/amd64",
                  "linux/arm64" = "linux/arm64"
                ),
                selected = "default"
              ),
              shiny::checkboxInput(
                inputId = "use_ppm",
                label = "Use Posit Package Manager Linux binary repos",
                value = TRUE
              ),
              shiny::div(
                class = "text-muted small pt-3",
                "All recipes enforce pinned base tags, non-root execution, and clean apt layers."
              )
            )
          )
        ),
        bslib::layout_columns(
          col_widths = c(4, 4, 4),
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::tags$span("Dockerfile", class = "fw-semibold"),
              shiny::div(
                shiny::tags$button(
                  type = "button",
                  class = "btn btn-sm btn-outline-secondary me-1",
                  onclick = "rcapsuleCopyPre('dockerfile_code', this)",
                  "Copy"
                ),
                shiny::downloadButton("dl_dockerfile", "Download", class = "btn-sm btn-primary")
              )
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("dockerfile_preview")
            )
          ),
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::tags$span("docker-compose.yml", class = "fw-semibold"),
              shiny::div(
                shiny::tags$button(
                  type = "button",
                  class = "btn btn-sm btn-outline-secondary me-1",
                  onclick = "rcapsuleCopyPre('compose_code', this)",
                  "Copy"
                ),
                shiny::downloadButton("dl_compose", "Download", class = "btn-sm btn-primary")
              )
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("compose_preview")
            )
          ),
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::tags$span("Apptainer.def", class = "fw-semibold"),
              shiny::div(
                shiny::tags$button(
                  type = "button",
                  class = "btn btn-sm btn-outline-secondary me-1",
                  onclick = "rcapsuleCopyPre('apptainer_code', this)",
                  "Copy"
                ),
                shiny::downloadButton("dl_apptainer", "Download", class = "btn-sm btn-primary")
              )
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("apptainer_preview")
            )
          )
        )
      )
    ),
    bslib::nav_panel(
      title = "Live Sandbox Verification",
      shiny::div(
        class = "container-fluid px-4 pb-4",
        bslib::card(
          fill = FALSE,
          class = "mb-3",
          bslib::card_body(
            fill = FALSE,
            bslib::layout_columns(
              col_widths = c(3, 5, 4),
              shiny::numericInput(
                inputId = "verify_seed",
                label = "Deterministic RNG Seed",
                value = 2026L,
                min = 1L,
                step = 1L
              ),
              shiny::div(
                style = "padding-top: 1.9rem;",
                shiny::actionButton(
                  inputId = "run_verify",
                  label = "Run Isolated Sandbox Verification",
                  class = "btn-success w-100 fw-semibold"
                )
              ),
              shiny::div(
                style = "padding-top: 1.9rem;",
                shiny::downloadButton(
                  outputId = "dl_certificate_html",
                  label = "Download HTML Certificate",
                  class = "btn-outline-primary w-100"
                )
              )
            )
          )
        ),
        shiny::uiOutput("verify_kpis"),
        bslib::layout_columns(
          col_widths = c(7, 5),
          bslib::card(
            fill = FALSE,
            bslib::card_header("SHA-256 Artifact Hash Comparison"),
            bslib::card_body(
              fill = FALSE,
              shiny::tableOutput("verify_artifact_table")
            )
          ),
          bslib::card(
            fill = FALSE,
            bslib::card_header("Verification Certificate Preview (Markdown)"),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("verify_cert_preview")
            )
          )
        )
      )
    ),
    bslib::nav_panel(
      title = "SBOM & FAIR Archive",
      shiny::div(
        class = "container-fluid px-4 pb-4",
        bslib::layout_columns(
          col_widths = c(6, 6),
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::div(
                shiny::tags$span("CycloneDX 1.5 SBOM ", class = "fw-semibold"),
                shiny::uiOutput("sbom_valid_badge", inline = TRUE)
              ),
              shiny::downloadButton("dl_sbom", "Download sbom.cdx.json", class = "btn-sm btn-primary")
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("sbom_preview")
            )
          ),
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::div(
                shiny::tags$span("W3C RO-Crate 1.1 JSON-LD ", class = "fw-semibold"),
                shiny::uiOutput("rocrate_valid_badge", inline = TRUE)
              ),
              shiny::downloadButton("dl_rocrate", "Download ro-crate-metadata.json", class = "btn-sm btn-primary")
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("rocrate_preview")
            )
          )
        ),
        bslib::layout_columns(
          col_widths = c(6, 6),
          class = "mt-3",
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::tags$span("Zenodo / OSF Deposit (.zenodo.json)", class = "fw-semibold"),
              shiny::downloadButton("dl_zenodo", "Download .zenodo.json", class = "btn-sm btn-primary")
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("zenodo_preview")
            )
          ),
          bslib::card(
            fill = FALSE,
            bslib::card_header(
              class = "d-flex justify-content-between align-items-center",
              shiny::tags$span("GitHub Actions CI Workflow", class = "fw-semibold"),
              shiny::downloadButton("dl_gha", "Download rcapsule-verify.yaml", class = "btn-sm btn-primary")
            ),
            bslib::card_body(
              fill = FALSE,
              shiny::uiOutput("gha_preview")
            )
          )
        )
      )
    ),
    bslib::nav_spacer(),
    bslib::nav_item(
      bslib::input_dark_mode(id = "color_mode", mode = "light")
    )
  )
}

# Build server function for rcapsule Studio
rcapsule_studio_server <- function(initial_project_dir = NULL) {
  function(input, output, session) {
    demo_dir <- create_studio_demo_project()
    session$onSessionEnded(function() {
      unlink(demo_dir, recursive = TRUE, force = TRUE)
    })

    active_dir_rv <- shiny::reactiveVal(initial_project_dir %||% demo_dir)
    verify_state_rv <- shiny::reactiveVal(NULL)

    shiny::observeEvent(list(input$source_mode, input$reload_project), {
      mode <- input$source_mode %||% "demo"
      if (identical(mode, "demo")) {
        active_dir_rv(demo_dir)
      } else {
        cand <- trimws(as.character(input$custom_path %||% ""))
        if (!nzchar(cand) || !fs::dir_exists(cand)) {
          shiny::showNotification(
            "Custom directory does not exist; keeping current project.",
            type = "warning"
          )
          return()
        }
        active_dir_rv(normalize_project_path(cand, must_exist = TRUE))
      }
      verify_state_rv(NULL)
    }, ignoreInit = TRUE)

    scan_res <- shiny::reactive({
      scan_project(active_dir_rv())
    })

    recipes_res <- shiny::reactive({
      sc <- scan_res()
      plat_raw <- input$target_platform %||% "default"
      plat <- if (identical(plat_raw, "default")) NULL else plat_raw
      ppm_flag <- isTRUE(input$use_ppm)

      df <- compile_dockerfile(sc, platform = plat, use_ppm = ppm_flag)
      dc <- compile_compose(sc, platform = plat)
      ap <- compile_apptainer(sc)

      list(
        dockerfile = df,
        compose = dc,
        apptainer = ap,
        lint_df = lint_container_spec(df),
        lint_dc = lint_container_spec(dc),
        lint_ap = lint_container_spec(ap)
      )
    })

    # Discover candidate outputs inside active project for manifest creation
    detect_project_outputs <- function(root) {
      res_dir <- file.path(root, "results")
      if (fs::dir_exists(res_dir)) {
        cand <- fs::dir_ls(res_dir, recurse = TRUE, type = "file")
        if (length(cand) > 0L) {
          return(sort(vapply(as.character(cand), rel_path, character(1L), start = root, USE.NAMES = FALSE)))
        }
      }
      NULL
    }

    manifest_res <- shiny::reactive({
      root <- active_dir_rv()
      sc <- scan_res()
      seed_val <- suppressWarnings(as.integer(input$verify_seed %||% 2026L))
      if (is.na(seed_val)) seed_val <- 2026L
      inputs_arg <- if (fs::dir_exists(file.path(root, "data"))) "data" else NULL
      outputs_arg <- detect_project_outputs(root)
      create_capsule_manifest(
        path = root,
        scan = sc,
        inputs = inputs_arg,
        outputs = outputs_arg,
        seed = seed_val
      )
    })

    fair_res <- shiny::reactive({
      root <- active_dir_rv()
      sc <- scan_res()
      mf <- manifest_res()
      ver_bundle <- verify_state_rv()
      ver_obj <- if (!is.null(ver_bundle)) ver_bundle$verification else NULL

      sbom <- export_sbom(root, scan = sc, manifest = mf)
      sbom_val <- validate_sbom(sbom)
      roc <- export_rocrate(root, manifest = mf, sbom = sbom, verification = ver_obj)
      roc_val <- validate_rocrate(roc)
      zen <- export_zenodo_metadata(root, manifest = mf)

      gha_tmp <- tempfile("rcapsule_studio_gha_")
      fs::dir_create(gha_tmp)
      on.exit(unlink(gha_tmp, recursive = TRUE, force = TRUE), add = TRUE)
      gha <- use_rcapsule_github_action(gha_tmp, entrypoint = sc$entrypoint, overwrite = TRUE)

      list(
        sbom = sbom,
        sbom_val = sbom_val,
        rocrate = roc,
        rocrate_val = roc_val,
        zenodo = zen,
        gha = gha
      )
    })

    output$active_project_banner <- shiny::renderUI({
      sc <- scan_res()
      shiny::div(
        class = "small text-muted mt-1",
        shiny::tags$strong("Active project: "),
        shiny::tags$code(sc$project_name),
        " | ",
        shiny::tags$strong("Entrypoint: "),
        shiny::tags$code(sc$entrypoint %||% "<none>"),
        " | ",
        shiny::tags$strong("Files scanned: "),
        nrow(sc$files)
      )
    })

    # Tab 1: KPI value boxes, toolchains, lint scorecard, tables
    output$kpi_project_type <- shiny::renderUI({
      sc <- scan_res()
      bslib::value_box(
        title = "Project Type",
        value = toupper(sc$project_type),
        theme = "primary"
      )
    })

    output$kpi_r_packages <- shiny::renderUI({
      sc <- scan_res()
      n_ext <- sum(!sc$packages$is_base)
      bslib::value_box(
        title = "External R Packages",
        value = as.character(n_ext),
        theme = "success"
      )
    })

    output$kpi_sysreqs <- shiny::renderUI({
      sc <- scan_res()
      n_apt <- length(unique(sc$sysreqs$apt_package))
      bslib::value_box(
        title = "OS apt Sysreqs",
        value = as.character(n_apt),
        theme = "info"
      )
    })

    output$kpi_toolchains <- shiny::renderUI({
      sc <- scan_res()
      active <- names(sc$toolchains)[vapply(sc$toolchains, function(t) isTRUE(t$detected), logical(1L))]
      bslib::value_box(
        title = "Toolchains Detected",
        value = as.character(length(active)),
        theme = "secondary"
      )
    })

    output$toolchain_badges <- shiny::renderUI({
      sc <- scan_res()
      active <- sort(names(sc$toolchains)[vapply(sc$toolchains, function(t) isTRUE(t$detected), logical(1L))])
      if (length(active) == 0L) {
        return(shiny::tags$span(class = "rcapsule-pill", "Standard R"))
      }
      shiny::tagList(lapply(active, function(tc) {
        shiny::tags$span(class = "rcapsule-pill", toupper(tc))
      }))
    })

    output$lint_scorecard_table <- shiny::renderTable({
      rec <- recipes_res()
      data.frame(
        Target = c("Dockerfile", "docker-compose.yml", "Apptainer.def"),
        Status = vapply(list(rec$lint_df, rec$lint_dc, rec$lint_ap), function(x) {
          if (isTRUE(x$passed)) "PASS" else "FAIL"
        }, character(1L)),
        Errors = c(rec$lint_df$n_errors, rec$lint_dc$n_errors, rec$lint_ap$n_errors),
        Warnings = c(rec$lint_df$n_warnings, rec$lint_dc$n_warnings, rec$lint_ap$n_warnings),
        Info = c(rec$lint_df$n_info, rec$lint_dc$n_info, rec$lint_ap$n_info),
        stringsAsFactors = FALSE
      )
    }, striped = TRUE, hover = TRUE, width = "100%")

    output$sysreqs_table <- shiny::renderTable({
      sc <- scan_res()
      if (nrow(sc$sysreqs) == 0L) {
        return(data.frame(Message = "No extra OS apt libraries required beyond base R.", stringsAsFactors = FALSE))
      }
      df <- as.data.frame(sc$sysreqs[, c("apt_package", "stage", "required_by"), drop = FALSE])
      names(df) <- c("apt Package", "Stage", "Required By")
      df
    }, striped = TRUE, hover = TRUE, width = "100%")

    output$r_packages_table <- shiny::renderTable({
      sc <- scan_res()
      if (nrow(sc$packages) == 0L) {
        return(data.frame(Message = "No R package imports detected.", stringsAsFactors = FALSE))
      }
      df <- as.data.frame(sc$packages[, c("package", "version", "source", "required", "is_base"), drop = FALSE])
      df$version[is.na(df$version)] <- "<unpinned>"
      names(df) <- c("Package", "Version", "Source", "Required", "Base R")
      df
    }, striped = TRUE, hover = TRUE, width = "100%")

    # Tab 2: Multi-Target Recipes previews & downloads
    output$dockerfile_preview <- shiny::renderUI({
      shiny::tags$pre(id = "dockerfile_code", class = "rcapsule-code-box", recipes_res()$dockerfile$content)
    })
    output$compose_preview <- shiny::renderUI({
      shiny::tags$pre(id = "compose_code", class = "rcapsule-code-box", recipes_res()$compose$content)
    })
    output$apptainer_preview <- shiny::renderUI({
      shiny::tags$pre(id = "apptainer_code", class = "rcapsule-code-box", recipes_res()$apptainer$content)
    })

    output$dl_dockerfile <- shiny::downloadHandler(
      filename = function() "Dockerfile",
      content = function(file) writeLines(recipes_res()$dockerfile$lines, file, useBytes = TRUE)
    )
    output$dl_compose <- shiny::downloadHandler(
      filename = function() "docker-compose.yml",
      content = function(file) writeLines(recipes_res()$compose$lines, file, useBytes = TRUE)
    )
    output$dl_apptainer <- shiny::downloadHandler(
      filename = function() "Apptainer.def",
      content = function(file) writeLines(recipes_res()$apptainer$lines, file, useBytes = TRUE)
    )

    # Tab 3: Live Sandbox Verification
    shiny::observeEvent(input$run_verify, {
      root <- active_dir_rv()
      mf <- manifest_res()
      ver <- verify_capsule(manifest = mf, path = root, runner = "sandbox")
      cert <- render_certificate(ver, format = "both")
      verify_state_rv(list(manifest = mf, verification = ver, certificate = cert))
    })

    output$verify_kpis <- shiny::renderUI({
      vs <- verify_state_rv()
      if (is.null(vs)) {
        return(shiny::div(
          class = "alert alert-info",
          "Click 'Run Isolated Sandbox Verification' to hash inputs/scripts, replay the pipeline in a secret-scrubbed sandbox, and verify output SHA-256 digests."
        ))
      }
      ver <- vs$verification
      verdict_txt <- switch(
        ver$status,
        verified_exact = "VERIFIED (EXACT)",
        verified_within_tolerance = "VERIFIED (TOLERANCE)",
        "FAILED"
      )
      verdict_theme <- if (isTRUE(ver$passed)) "success" else "danger"
      n_tot <- nrow(ver$output_checks)
      n_ok <- sum(ver$output_checks$passed)

      bslib::layout_columns(
        col_widths = c(3, 3, 3, 3),
        class = "mb-3",
        bslib::value_box(title = "Verification Verdict", value = verdict_txt, theme = verdict_theme),
        bslib::value_box(title = "Outputs Verified", value = paste0(n_ok, " / ", n_tot), theme = "primary"),
        bslib::value_box(title = "Sandbox Duration", value = paste0(ver$duration_sec, "s"), theme = "info"),
        bslib::value_box(title = "Scrubbed Secret Vars", value = as.character(length(ver$scrubbed_env_vars)), theme = "secondary")
      )
    })

    output$verify_artifact_table <- shiny::renderTable({
      vs <- verify_state_rv()
      if (is.null(vs)) {
        return(data.frame(Message = "Verification has not been run yet.", stringsAsFactors = FALSE))
      }
      oc <- vs$verification$output_checks
      if (nrow(oc) == 0L) {
        return(data.frame(Message = "No output artifacts recorded in capsule manifest.", stringsAsFactors = FALSE))
      }
      data.frame(
        Artifact = oc$path,
        Status = oc$status,
        Expected_SHA256 = substr(oc$expected_sha256, 1L, 14L),
        Actual_SHA256 = ifelse(is.na(oc$actual_sha256), "<missing>", substr(oc$actual_sha256, 1L, 14L)),
        Detail = oc$details,
        stringsAsFactors = FALSE
      )
    }, striped = TRUE, hover = TRUE, width = "100%")

    output$verify_cert_preview <- shiny::renderUI({
      vs <- verify_state_rv()
      if (is.null(vs)) {
        return(shiny::tags$p(class = "text-muted", "Certificate preview will appear after running sandbox verification."))
      }
      shiny::tags$pre(class = "rcapsule-code-box", vs$certificate$markdown)
    })

    output$dl_certificate_html <- shiny::downloadHandler(
      filename = function() "capsule_certificate.html",
      content = function(file) {
        vs <- verify_state_rv()
        if (is.null(vs)) {
          ver <- verify_capsule(manifest = manifest_res(), path = active_dir_rv(), runner = "sandbox")
          cert <- render_certificate(ver, format = "html")
          writeLines(cert$html, file, useBytes = TRUE)
        } else {
          writeLines(vs$certificate$html, file, useBytes = TRUE)
        }
      }
    )

    # Tab 4: SBOM & FAIR Archive previews & downloads
    output$sbom_valid_badge <- shiny::renderUI({
      val <- fair_res()$sbom_val
      cls <- if (isTRUE(val$valid)) "rcapsule-pill rcapsule-pill-pass" else "rcapsule-pill rcapsule-pill-fail"
      lbl <- if (isTRUE(val$valid)) paste0("VALID (", val$n_components, " components)") else "INVALID"
      shiny::tags$span(class = cls, lbl)
    })

    output$rocrate_valid_badge <- shiny::renderUI({
      val <- fair_res()$rocrate_val
      cls <- if (isTRUE(val$valid)) "rcapsule-pill rcapsule-pill-pass" else "rcapsule-pill rcapsule-pill-fail"
      lbl <- if (isTRUE(val$valid)) paste0("VALID (", val$n_entities, " entities)") else "INVALID"
      shiny::tags$span(class = cls, lbl)
    })

    output$sbom_preview <- shiny::renderUI({
      shiny::tags$pre(class = "rcapsule-code-box", fair_res()$sbom$json)
    })
    output$rocrate_preview <- shiny::renderUI({
      shiny::tags$pre(class = "rcapsule-code-box", fair_res()$rocrate$json)
    })
    output$zenodo_preview <- shiny::renderUI({
      shiny::tags$pre(class = "rcapsule-code-box", fair_res()$zenodo$json)
    })
    output$gha_preview <- shiny::renderUI({
      shiny::tags$pre(class = "rcapsule-code-box", fair_res()$gha$content)
    })

    output$dl_sbom <- shiny::downloadHandler(
      filename = function() "sbom.cdx.json",
      content = function(file) writeLines(enc2utf8(fair_res()$sbom$json), file, useBytes = TRUE)
    )
    output$dl_rocrate <- shiny::downloadHandler(
      filename = function() "ro-crate-metadata.json",
      content = function(file) writeLines(enc2utf8(fair_res()$rocrate$json), file, useBytes = TRUE)
    )
    output$dl_zenodo <- shiny::downloadHandler(
      filename = function() ".zenodo.json",
      content = function(file) writeLines(enc2utf8(fair_res()$zenodo$json), file, useBytes = TRUE)
    )
    output$dl_gha <- shiny::downloadHandler(
      filename = function() "rcapsule-verify.yaml",
      content = function(file) writeLines(fair_res()$gha$lines, file, useBytes = TRUE)
    )
  }
}

#' Construct the Interactive `rcapsule` Shiny Reproducibility Studio App
#'
#' Builds and returns a `shiny.appobj` for the interactive `bslib`/Shiny
#' Reproducibility Capsule Studio without launching a web server. Includes a
#' bundled live demo scientific project (with optional custom local project
#' loading), Light/Dark mode toggle, and four interactive tabs covering project
#' scanning and security linting, multi-target container recipes, live isolated
#' sandbox verification with HTML certificate download, and CycloneDX 1.5 SBOM,
#' W3C RO-Crate 1.1, `.zenodo.json`, and GitHub Actions CI exports.
#'
#' @param project_dir Optional path to a local project directory to pre-select
#'   in the Studio. If `NULL` (default), loads the bundled live demo study.
#'
#' @return A `shiny.appobj` object suitable for [shiny::runApp()] or
#'   deployment.
#' @export
#' @examples
#' if (requireNamespace("shiny", quietly = TRUE) &&
#'     requireNamespace("bslib", quietly = TRUE)) {
#'   app <- rcapsule_app()
#'   inherits(app, "shiny.appobj")
#' }
rcapsule_app <- function(project_dir = NULL) {
  rlang::check_installed(c("shiny", "bslib"), reason = "to launch the rcapsule Shiny Studio")
  init_dir <- NULL
  if (!is.null(project_dir)) {
    init_dir <- normalize_project_path(project_dir, must_exist = TRUE)
  }
  shiny::shinyApp(
    ui = rcapsule_studio_ui(initial_project_dir = init_dir),
    server = rcapsule_studio_server(initial_project_dir = init_dir)
  )
}

#' Launch the Interactive `rcapsule` Shiny Reproducibility Studio
#'
#' Convenience launcher for [rcapsule_app()]. Set `launch = FALSE` to construct
#' and return the `shiny.appobj` without starting a blocking Shiny server (for
#' example, in automated tests or programmatic deployment scripts).
#'
#' @param launch.browser Logical; passed to [shiny::runApp()]. Defaults to
#'   `interactive()`.
#' @param port Optional TCP port number passed to [shiny::runApp()].
#' @param launch Logical flag; if `TRUE` (default), starts the interactive
#'   Shiny application via [shiny::runApp()]. If `FALSE`, returns the
#'   `shiny.appobj` immediately without blocking.
#' @param project_dir Optional path to a local project directory to pre-load.
#' @param ... Additional arguments forwarded to [shiny::runApp()].
#'
#' @return If `launch = FALSE`, returns a `shiny.appobj` object; otherwise
#'   runs the Shiny application interactively.
#' @export
#' @examples
#' if (requireNamespace("shiny", quietly = TRUE) &&
#'     requireNamespace("bslib", quietly = TRUE)) {
#'   app <- run_rcapsule_app(launch = FALSE)
#'   inherits(app, "shiny.appobj")
#' }
run_rcapsule_app <- function(launch.browser = interactive(),
                             port = NULL,
                             launch = TRUE,
                             project_dir = NULL,
                             ...) {
  rlang::check_installed(c("shiny", "bslib"), reason = "to launch the rcapsule Shiny Studio")
  if (!is.logical(launch) || length(launch) != 1L || is.na(launch)) {
    cli::cli_abort("{.arg launch} must be a single non-NA logical value (TRUE or FALSE).")
  }
  app <- rcapsule_app(project_dir = project_dir)
  if (!isTRUE(launch)) {
    return(app)
  }
  shiny::runApp(app, port = port, launch.browser = launch.browser, ...)
}
