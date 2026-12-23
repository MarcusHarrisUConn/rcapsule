# Validate a W3C RO-Crate 1.1 Metadata Document

Validates an `rcapsule_rocrate` object, a parsed JSON-LD list, or a path
to `ro-crate-metadata.json` against W3C RO-Crate 1.1 context, metadata
descriptor, Root Data Entity, unique `@id`, ISO-8601 date, and internal
referential integrity rules.

## Usage

``` r
validate_rocrate(rocrate)
```

## Arguments

- rocrate:

  An `rcapsule_rocrate` object from
  [`export_rocrate()`](https://marcusharrisphd.com/rcapsule/reference/export_rocrate.md),
  a parsed JSON-LD list, or a file path to `ro-crate-metadata.json`.

## Value

An S3 object of class `rcapsule_rocrate_validation` containing `valid`
(logical), `spec_version`, `n_entities`, `n_parts`, `n_errors`, and
`issues` (a tibble with columns `rule`, `severity`, `path`, and
`message`).

## Examples

``` r
tmp <- tempfile("rcapsule_rocrate_val_")
dir.create(tmp)
writeLines("x <- 1", file.path(tmp, "run.R"))
rc <- export_rocrate(tmp)
val <- validate_rocrate(rc)
val$valid
#> [1] TRUE
unlink(tmp, recursive = TRUE)
```
