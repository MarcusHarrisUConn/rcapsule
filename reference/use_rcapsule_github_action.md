# Generate a GitHub Actions Capsule Verification Workflow

Writes a ready-to-use `.github/workflows/rcapsule-verify.yaml` workflow
into `path` that replays and verifies the reproducibility capsule in an
isolated sandbox on every push and pull request, exports and validates a
CycloneDX 1.5 SBOM, renders HTML and Markdown verification certificates,
and uploads them as CI build artifacts.

## Usage

``` r
use_rcapsule_github_action(path = ".", entrypoint = NULL, overwrite = FALSE)
```

## Arguments

- path:

  Path to the project root directory. Defaults to `"."`.

- entrypoint:

  Optional project-relative runnable entrypoint override (for example,
  `"run.R"`). If `NULL`, the workflow uses the entrypoint recorded in
  `capsule.json` or auto-detected by
  [`scan_project()`](https://marcusharrisphd.com/rcapsule/reference/scan_project.md).

- overwrite:

  Logical; if `FALSE` (default), aborts when
  `.github/workflows/rcapsule-verify.yaml` already exists.

## Value

An S3 object of class `rcapsule_github_action` containing `path`,
`content`, `lines`, and `entrypoint`.

## Examples

``` r
tmp <- tempfile("rcapsule_gha_")
dir.create(tmp)
writeLines("x <- 1", file.path(tmp, "run.R"))
wf <- use_rcapsule_github_action(tmp, entrypoint = "run.R")
wf
#> 
#> ── rcapsule GitHub Actions Verification Workflow ───────────────────────────────
#> • Workflow file:
#> /tmp/RtmpPrNJg4/rcapsule_gha_1946199ab85e/.github/workflows/rcapsule-verify.yaml
#> • Entrypoint: "run.R"
#> • Lines: 65
unlink(tmp, recursive = TRUE)
```
