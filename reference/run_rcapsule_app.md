# Launch the Interactive `rcapsule` Shiny Reproducibility Studio

Convenience launcher for
[`rcapsule_app()`](https://marcusharrisphd.com/rcapsule/reference/rcapsule_app.md).
Set `launch = FALSE` to construct and return the `shiny.appobj` without
starting a blocking Shiny server (for example, in automated tests or
programmatic deployment scripts).

## Usage

``` r
run_rcapsule_app(
  launch.browser = interactive(),
  port = NULL,
  launch = TRUE,
  project_dir = NULL,
  ...
)
```

## Arguments

- launch.browser:

  Logical; passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).
  Defaults to
  [`interactive()`](https://rdrr.io/r/base/interactive.html).

- port:

  Optional TCP port number passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).

- launch:

  Logical flag; if `TRUE` (default), starts the interactive Shiny
  application via
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html). If
  `FALSE`, returns the `shiny.appobj` immediately without blocking.

- project_dir:

  Optional path to a local project directory to pre-load.

- ...:

  Additional arguments forwarded to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).

## Value

If `launch = FALSE`, returns a `shiny.appobj` object; otherwise runs the
Shiny application interactively.

## Examples

``` r
if (requireNamespace("shiny", quietly = TRUE) &&
    requireNamespace("bslib", quietly = TRUE)) {
  app <- run_rcapsule_app(launch = FALSE)
  inherits(app, "shiny.appobj")
}
#> [1] TRUE
```
