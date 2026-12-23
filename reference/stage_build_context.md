# Stage a Hardened, Secret-Scrubbed Container Build Context

Copies a clean, deterministic subset of project files into `out_dir`
ready for `docker build` or `apptainer build`, writes a hardened
`.dockerignore`, and enforces strict secret scrubbing and symlink-escape
confinement. Secret files (`.Renviron`, `.env`, `.env.*`, `*.pem`,
`*.key`, `id_rsa`, `.netrc`, `.git/config` with embedded credentials,
`.Rprofile` with hardcoded secrets) and external symlinks are
automatically excluded during directory staging and explicitly refused
if requested in `include`.

## Usage

``` r
stage_build_context(
  path = ".",
  out_dir,
  include = NULL,
  exclude_secrets = TRUE,
  overwrite = FALSE
)
```

## Arguments

- path:

  Path to the source project root directory. Defaults to `"."`.

- out_dir:

  Destination directory for the staged container build context.

- include:

  Optional character vector of project-relative file or directory paths
  to stage. If `NULL` (default), stages all clean project files while
  excluding secrets, VCS directories, caches, and external symlinks.

- exclude_secrets:

  Logical; if `TRUE` (default), scrubs/refuses secret and credential
  files, `.git/config` with embedded tokens, and `.Rprofile` containing
  hardcoded secrets.

- overwrite:

  Logical; if `FALSE` (default), aborts when `out_dir` already exists
  and is non-empty.

## Value

An S3 object of class `rcapsule_build_context` containing `source_dir`,
`out_dir`, `staged_files`, `n_staged`, `excluded_secrets`,
`excluded_symlinks`, `dockerignore_path`, and `sha256_manifest`.

## Examples

``` r
src <- tempfile("rcapsule_ctx_src_")
dst <- tempfile("rcapsule_ctx_dst_")
dir.create(src)
writeLines("x <- 1", file.path(src, "run.R"))
writeLines("OPENAI_API_KEY=secret", file.path(src, ".env"))
ctx <- stage_build_context(src, out_dir = dst)
ctx
#> 
#> ── rcapsule Hardened Build Context ─────────────────────────────────────────────
#> • Source: /tmp/RtmpPrNJg4/rcapsule_ctx_src_1946768b69ba
#> • Staged directory: /tmp/RtmpPrNJg4/rcapsule_ctx_dst_194679f01441
#> • Staged files: 2 (including hardened .dockerignore)
#> • Scrubbed secret files: 1
#> • Blocked external symlinks: 0
unlink(c(src, dst), recursive = TRUE)
```
