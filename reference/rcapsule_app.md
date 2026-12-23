# Construct the Interactive `rcapsule` Shiny Reproducibility Studio App

Builds and returns a `shiny.appobj` for the interactive `bslib`/Shiny
Reproducibility Capsule Studio without launching a web server. Includes
a bundled live demo scientific project (with optional custom local
project loading), Light/Dark mode toggle, and four interactive tabs
covering project scanning and security linting, multi-target container
recipes, live isolated sandbox verification with HTML certificate
download, and CycloneDX 1.5 SBOM, W3C RO-Crate 1.1, `.zenodo.json`, and
GitHub Actions CI exports.

## Usage

``` r
rcapsule_app(project_dir = NULL)
```

## Arguments

- project_dir:

  Optional path to a local project directory to pre-select in the
  Studio. If `NULL` (default), loads the bundled live demo study.

## Value

A `shiny.appobj` object suitable for
[`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html) or
deployment.

## Examples

``` r
if (requireNamespace("shiny", quietly = TRUE) &&
    requireNamespace("bslib", quietly = TRUE)) {
  app <- rcapsule_app()
  inherits(app, "shiny.appobj")
}
#> [1] TRUE
```
