# Export Zenodo / OSF Archival Deposit Metadata (`.zenodo.json`)

Generates a standards-compliant `.zenodo.json` archival metadata
descriptor suitable for Zenodo, Open Science Framework (OSF), and
institutional repository deposits. Automatically embeds the capsule
identifier, R runtime version, SHA-256 manifest content digest, detected
scientific toolchains, and software reproducibility keywords.

## Usage

``` r
export_zenodo_metadata(
  path = ".",
  manifest = NULL,
  title = NULL,
  creators = NULL,
  license = "MIT",
  keywords = character(),
  output = NULL
)
```

## Arguments

- path:

  Path to the project root directory. Defaults to `"."`.

- manifest:

  Optional `rcapsule_manifest` object or path to `capsule.json`. If
  `NULL`, reads `file.path(path, "capsule.json")` when present or
  creates a fresh manifest via
  [`create_capsule_manifest()`](https://marcusharrisphd.com/rcapsule/reference/create_capsule_manifest.md).

- title:

  Optional deposit title. Defaults to
  `paste0(project_name, ": Reproducible Research Capsule")`.

- creators:

  Optional author specification: `NULL` (auto-detected from
  `DESCRIPTION` when present), a character vector of names (for example,
  `"Harris, Marcus"`), a
  [`utils::person()`](https://rdrr.io/r/utils/person.html) vector, or a
  list of named lists with `name` and optional `affiliation` and `orcid`
  fields.

- license:

  SPDX license identifier string (defaults to `"MIT"`).

- keywords:

  Optional character vector of additional deposit keywords merged with
  automatically derived reproducibility and toolchain keywords.

- output:

  Optional file path to write `.zenodo.json`. If `NULL`, returns the
  metadata object in memory.

## Value

An S3 object of class `rcapsule_zenodo` with fields `metadata`
(structured list), `json` (pretty UTF-8 JSON string), `path` (written
path or `NULL`), `capsule_id`, `r_version`, and `content_digest`.

## Examples

``` r
tmp <- tempfile("rcapsule_zenodo_")
dir.create(tmp)
writeLines("x <- 1:5", file.path(tmp, "run.R"))
z <- export_zenodo_metadata(tmp, creators = "Harris, Marcus")
z
#> 
#> ── rcapsule Zenodo Deposit Metadata (.zenodo.json) ─────────────────────────────
#> • Title: rcapsule_zenodo_194650e80b7f: Reproducible Research Capsule
#> • Capsule ID: "cap_ebe9af25bb43" | R: "4.6.2" | License: "MIT"
#> • Manifest SHA-256: "0bf507a9f6636678"...
#> • Creators: 1 | Keywords: 5
#> • Output file: <in memory>
unlink(tmp, recursive = TRUE)
```
