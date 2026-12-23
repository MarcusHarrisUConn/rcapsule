# rcapsule

> Compile any R project, Quarto manuscript, `targets` pipeline, or Shiny
> app into lean Docker/Apptainer containers with cryptographic
> reproducibility verification.

`rcapsule` bridges the reproducibility gap between R package lockfiles
(`renv.lock`) and the underlying operating system, native libraries,
compiled scientific toolchains, cross-architecture builds, and output
verification required for durable open science and production
deployment.

- **Documentation website:** <https://marcusharrisphd.com/rcapsule/>
- **Source repository:** <https://github.com/MarcusHarrisUConn/rcapsule>

## Why `rcapsule`?

- **`renv` stops at the R library layer.** Projects still break across
  machines due to mismatched OS system libraries (`libgdal-dev`,
  `libxml2-dev`, `libharfbuzz-dev`), C++ compilers, `CmdStan`,
  `TMB`/`RTMB`, `JAGS`, `Rust`, `Python`/`reticulate`, `Quarto`,
  `LaTeX`/`TinyTeX`, or hidden `.Rprofile` traps.
- **Multi-target & cross-architecture portability.** Compile pinned,
  Posit PPM binary-accelerated multi-stage `Dockerfile`s (with
  `--platform=linux/amd64` / `linux/arm64` support), production
  multi-service `docker-compose.yml` stacks (Shiny + async worker +
  reverse proxy), and HPC-ready Apptainer `.def` recipes from a single
  project scan.
- **Cryptographic proof & peer-review bundles.** Hash inputs, scripts,
  container specs, seeds, environment digests, and outputs into a
  tamper-evident, optionally `HMAC-SHA256`-signed `capsule.json`, verify
  in an isolated sandbox (with ambient secret scrubbing) or Docker
  container, compare runs across machines with
  [`diff_capsules()`](https://marcusharrisphd.com/rcapsule/reference/diff_capsules.md),
  and export zip-slip-safe journal supplements via
  [`export_capsule_bundle()`](https://marcusharrisphd.com/rcapsule/reference/export_capsule_bundle.md).

## Core Capabilities

| Pillar | Key Functions | What It Does |
|:---|:---|:---|
| **1. Project & Toolchain Scanner** | [`scan_project()`](https://marcusharrisphd.com/rcapsule/reference/scan_project.md), [`sysreqs_db()`](https://marcusharrisphd.com/rcapsule/reference/sysreqs_db.md), [`resolve_sysreqs()`](https://marcusharrisphd.com/rcapsule/reference/resolve_sysreqs.md) | Parses R scripts (`library`, `pacman::p_load`, [`xfun::pkg_attach`](https://rdrr.io/pkg/xfun/man/pkg_attach.html), `box::use`, `::`), Quarto/Rmd chunks, `DESCRIPTION`, `renv.lock` (including non-CRAN remotes), `_targets.R`, `here::here()`, `.Rprofile` hazards, and host architecture to resolve OS `apt` libraries and toolchains (`C++`, `CmdStan`, `TMB`/`RTMB`, `JAGS`, `Rust`, `Java`, `Python`, `Quarto`, `LaTeX`). |
| **2. Multi-Target Container Compiler, HPC Handoff & Linter** | [`compile_dockerfile()`](https://marcusharrisphd.com/rcapsule/reference/compile_dockerfile.md), [`compile_compose()`](https://marcusharrisphd.com/rcapsule/reference/compile_compose.md), [`compile_apptainer()`](https://marcusharrisphd.com/rcapsule/reference/compile_apptainer.md), [`as_apptainer_spec()`](https://marcusharrisphd.com/rcapsule/reference/as_apptainer_spec.md), [`lint_container_spec()`](https://marcusharrisphd.com/rcapsule/reference/lint_container_spec.md) | Emits pinned, layer-cached multi-stage Dockerfiles (`platform`, Posit PPM binaries), hardened Shiny + worker + proxy Compose stacks, HPC Apptainer `.def` recipes, and plain-list Apptainer descriptors for HPC orchestrators; statically audits specs for `:latest` tags, `curl\|sh`, root execution, `network_mode: host`, `docker.sock` mounts, and baked secrets. |
| **3. Cryptographic Provenance, SBOM, FAIR Archive & Diffing** | [`create_capsule_manifest()`](https://marcusharrisphd.com/rcapsule/reference/create_capsule_manifest.md), [`sign_manifest()`](https://marcusharrisphd.com/rcapsule/reference/sign_manifest.md), [`verify_manifest_integrity()`](https://marcusharrisphd.com/rcapsule/reference/verify_manifest_integrity.md), [`diff_capsules()`](https://marcusharrisphd.com/rcapsule/reference/diff_capsules.md), [`export_sbom()`](https://marcusharrisphd.com/rcapsule/reference/export_sbom.md), [`validate_sbom()`](https://marcusharrisphd.com/rcapsule/reference/validate_sbom.md), [`export_zenodo_metadata()`](https://marcusharrisphd.com/rcapsule/reference/export_zenodo_metadata.md), [`export_rocrate()`](https://marcusharrisphd.com/rcapsule/reference/export_rocrate.md), [`validate_rocrate()`](https://marcusharrisphd.com/rcapsule/reference/validate_rocrate.md) | Generates canonical UTF-8 `capsule.json` (schema v1.0.0) with Git state, environment digest, RNG kind/seed, `SHA-256` hashes, and constant-time `HMAC-SHA256` verification; exports and validates CycloneDX 1.5 SBOMs, W3C RO-Crate 1.1 research objects, and `.zenodo.json` deposit descriptors; diffs runs across machines (`Laptop` vs. `HPC`). |
| **4. Isolated Auditor, Build Contexts, CI & Interactive Studio** | [`verify_capsule()`](https://marcusharrisphd.com/rcapsule/reference/verify_capsule.md), [`verify_with_script()`](https://marcusharrisphd.com/rcapsule/reference/verify_with_script.md), [`compare_artifacts()`](https://marcusharrisphd.com/rcapsule/reference/compare_artifacts.md), [`diagnose_reproducibility()`](https://marcusharrisphd.com/rcapsule/reference/diagnose_reproducibility.md), [`render_certificate()`](https://marcusharrisphd.com/rcapsule/reference/render_certificate.md), [`stage_build_context()`](https://marcusharrisphd.com/rcapsule/reference/stage_build_context.md), [`use_rcapsule_github_action()`](https://marcusharrisphd.com/rcapsule/reference/use_rcapsule_github_action.md), [`export_capsule_bundle()`](https://marcusharrisphd.com/rcapsule/reference/export_capsule_bundle.md), [`build_capsule()`](https://marcusharrisphd.com/rcapsule/reference/build_capsule.md), [`rcapsule_app()`](https://marcusharrisphd.com/rcapsule/reference/rcapsule_app.md), [`run_rcapsule_app()`](https://marcusharrisphd.com/rcapsule/reference/run_rcapsule_app.md) | Re-runs pipelines and external `.R` audit scripts in an isolated sandbox (scrubbing ambient host credentials) or Docker container, compares CSV/TSV/JSON/RDS outputs with exact and `atol`/`rtol` comparators, stages secret-scrubbed container build contexts, writes GitHub Actions verification workflows, renders CSP-hardened HTML5/Markdown certificates, packages journal-ready ZIP supplements, and provides an interactive `bslib`/Shiny Capsule Studio. |

## Installation

``` r

# Install from CRAN (once available)
install.packages("rcapsule")

# Or install the development version from GitHub
# remotes::install_github("MarcusHarrisUConn/rcapsule")
```

## Quick Start

``` r

library(rcapsule)

# 1. Scan, compile (pinned linux/amd64 + Posit PPM binaries), lint, sign, and verify
bundle <- build_capsule(
  path        = "path/to/project",
  targets     = c("dockerfile", "compose", "apptainer"),
  inputs      = "data/raw.csv",
  outputs     = c("results/summary.csv", "results/metrics.json"),
  seed        = 2026L,
  tolerances  = list(atol = 1e-4, rtol = 1e-4),
  key         = Sys.getenv("CAPSULE_SIGNING_KEY"),
  platform    = "linux/amd64",
  use_ppm     = TRUE,
  verify      = TRUE,
  certificate = TRUE
)

# 2. Compare manifests across runs or machines
diff_capsules("author_capsule.json", "reviewer_capsule.json")

# 3. Export & validate a CycloneDX 1.5 SBOM
sbom <- export_sbom("path/to/project", manifest = bundle$manifest, output = "sbom.cdx.json")
validate_sbom(sbom)

# 4. Diagnose any verification failure or cross-machine drift
diagnose_reproducibility(bundle$verification)

# 5. Export FAIR archival metadata (.zenodo.json, W3C RO-Crate 1.1) and GitHub Actions CI
export_zenodo_metadata("path/to/project", manifest = bundle$manifest, output = ".zenodo.json")
roc <- export_rocrate("path/to/project", manifest = bundle$manifest, sbom = sbom, verification = bundle$verification)
validate_rocrate(roc)
use_rcapsule_github_action("path/to/project")

# 6. Export a zip-slip-safe journal peer-review supplement bundle
export_capsule_bundle(
  path         = "path/to/project",
  output       = "journal_supplement.zip",
  manifest     = bundle$manifest,
  verification = bundle$verification,
  platform     = "linux/amd64"
)

# 7. Launch the interactive bslib/Shiny Reproducibility Capsule Studio
run_rcapsule_app()
```

## Vignettes & Guides

- [`vignette("getting-started", package = "rcapsule")`](https://marcusharrisphd.com/rcapsule/articles/getting-started.md):
  End-to-end reproducibility capsules, HMAC signing, tamper detection,
  and tolerance-aware verification.
- [`vignette("multi-target-containers", package = "rcapsule")`](https://marcusharrisphd.com/rcapsule/articles/multi-target-containers.md):
  Compiling Quarto manuscripts, production Shiny + async worker Compose
  stacks, and Bayesian HPC Apptainer recipes.
- [`vignette("journal-submission-workflow", package = "rcapsule")`](https://marcusharrisphd.com/rcapsule/articles/journal-submission-workflow.md):
  Signed peer-review capsules, cross-machine
  [`diff_capsules()`](https://marcusharrisphd.com/rcapsule/reference/diff_capsules.md),
  and
  [`export_capsule_bundle()`](https://marcusharrisphd.com/rcapsule/reference/export_capsule_bundle.md).
- [`vignette("troubleshooting-reproducibility", package = "rcapsule")`](https://marcusharrisphd.com/rcapsule/articles/troubleshooting-reproducibility.md):
  Monte Carlo `atol`/`rtol` tolerances, `.Rprofile` traps, `targets`
  pipelines, and Apple Silicon vs. `amd64` builds.
- [`vignette("sbom-and-supply-chain", package = "rcapsule")`](https://marcusharrisphd.com/rcapsule/articles/sbom-and-supply-chain.md):
  CycloneDX 1.5 SBOMs, automated
  [`diagnose_reproducibility()`](https://marcusharrisphd.com/rcapsule/reference/diagnose_reproducibility.md),
  HPC
  [`as_apptainer_spec()`](https://marcusharrisphd.com/rcapsule/reference/as_apptainer_spec.md),
  and isolated
  [`verify_with_script()`](https://marcusharrisphd.com/rcapsule/reference/verify_with_script.md)
  audits.
- See
  [`ARCHITECTURE.md`](https://marcusharrisphd.com/rcapsule/ARCHITECTURE.html)
  and
  [`SECURITY.md`](https://marcusharrisphd.com/rcapsule/SECURITY.html)
  for architecture and red-team security details.

## Quantitative Research Suite

`rcapsule` is part of an integrated six-package open-source R suite for
end-to-end quantitative, statistical, and computational research
workflows:

| Package | Focus |
|:---|:---|
| [`specshiny`](https://marcusharrisphd.com/specshiny/) | Declarative YAML-to-Shiny application compiler and verifiable bundle engine |
| [`airgapllm`](https://marcusharrisphd.com/airgapllm/) | Air-gapped local LLM workflows with HIPAA/IRB PII redaction and audit trails |
| [`llmmetric`](https://marcusharrisphd.com/llmmetric/) | Validated LLM measurement, inter-rater reliability, and PPI inference |
| [`statci`](https://marcusharrisphd.com/statci/) | Statistical verification, calibration, and manuscript auditing |
| [`slurmpilot`](https://marcusharrisphd.com/slurmpilot/) | Resilient Slurm HPC job orchestration, array recovery, and profiling |
| [**`rcapsule`**](https://marcusharrisphd.com/rcapsule/) | Reproducibility capsules, multi-target containerization, CycloneDX SBOMs, and verification |

## License

MIT © 2026 Marcus Harris
