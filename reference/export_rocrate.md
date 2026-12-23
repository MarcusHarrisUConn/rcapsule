# Export a W3C RO-Crate 1.1 Research Object Descriptor (`ro-crate-metadata.json`)

Generates a standards-compliant W3C RO-Crate 1.1 JSON-LD metadata graph
(`https://w3id.org/ro/crate/1.1`) describing a reproducible research
capsule and linking its source scripts, data inputs, generated output
artifacts, container recipes, provenance manifest (`capsule.json`),
optional CycloneDX 1.5 SBOM, and optional isolated verification audit
record.

## Usage

``` r
export_rocrate(
  path = ".",
  manifest = NULL,
  sbom = NULL,
  verification = NULL,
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

- sbom:

  Optional `rcapsule_sbom` object from
  [`export_sbom()`](https://marcusharrisphd.com/rcapsule/reference/export_sbom.md)
  or path to a CycloneDX JSON file to link into the RO-Crate graph.

- verification:

  Optional `rcapsule_verification` object from
  [`verify_capsule()`](https://marcusharrisphd.com/rcapsule/reference/verify_capsule.md)
  to record as a Schema.org `AssessAction` entity in the RO-Crate graph.

- output:

  Optional file path to write `ro-crate-metadata.json`. If `NULL`,
  returns the RO-Crate object in memory.

## Value

An S3 object of class `rcapsule_rocrate` containing `crate` (structured
JSON-LD list), `json` (pretty UTF-8 JSON-LD string), `path` (written
path or `NULL`), `spec_version` (`"1.1"`), `capsule_id`, `n_entities`,
and `n_parts`.

## Examples

``` r
tmp <- tempfile("rcapsule_rocrate_")
dir.create(tmp)
writeLines("write.csv(data.frame(x = 1:3), 'out.csv', row.names = FALSE)",
           file.path(tmp, "run.R"))
write.csv(data.frame(x = 1:3), file.path(tmp, "out.csv"), row.names = FALSE)
mf <- create_capsule_manifest(tmp, outputs = "out.csv", seed = 1L)
rc <- export_rocrate(tmp, manifest = mf)
validate_rocrate(rc)
#> 
#> ── W3C RO-Crate 1.1 Validation: VALID ──────────────────────────────────────────
#> • Entities: 6 | Linked parts: 3 | Errors: 0
unlink(tmp, recursive = TRUE)
```
