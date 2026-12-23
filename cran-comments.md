## Test environments

* Local macOS (aarch64-apple-darwin23), R 4.6.1 (`--as-cran` with `_R_CHECK_CRAN_INCOMING_REMOTE_=true` and `_R_CHECK_FORCE_SUGGESTS_=false`)
* GitHub Actions (5-platform matrix, all passing): `macos-latest` (release), `windows-latest` (release), `ubuntu-latest` (devel, release, oldrel-1)

## R CMD check results

0 errors | 0 warnings | 0 notes (full local check with PDF manual & vignettes)
0 errors | 0 warnings | 1 note (remote `--no-manual --as-cran` check: `New submission` only)

Checked with:
- `devtools::test()`: `PASS 859 | FAIL 0 | WARN 0 | SKIP 1` (1 guarded live-Docker integration skip; includes 142 permanent regression assertions in `tests/testthat/test-peer-redteam.R` and 114 new FAIR archive & Shiny Studio assertions in `tests/testthat/test-v070-archive-and-studio.R`)
- `covr::percent_coverage(covr::package_coverage())`: `94.46%`
- `urlchecker::url_check()`: PASS (`0` issues across all 13 URLs)
- `spelling::spell_check_package()`: `0` misspellings
- `rcmdcheck::rcmdcheck()` (full check including PDF manual and all 5 vignettes): `0 errors | 0 warnings | 0 notes`
- `rcmdcheck::rcmdcheck(args = c("--no-manual", "--as-cran"), env = c("_R_CHECK_CRAN_INCOMING_REMOTE_" = "true", "_R_CHECK_LIMIT_CORES_" = "true", "_R_CHECK_FORCE_SUGGESTS_" = "false"))`: `0 errors | 0 warnings | 1 note` (`New submission` only)
- Source tarball `rcapsule_0.7.0.tar.gz`: 308.0 KiB

## CRAN Policy Compliance Notes

* Release version 0.7.0 (zero new `Imports` added; `bslib` added to `Suggests` alongside `shiny`, strictly guarded via `rlang::check_installed()`).
* All examples, tests, and vignettes write exclusively to `tempdir()`/`tempfile()` and clean up after themselves; no global options, `par()`, environment variables, `.GlobalEnv` bindings, or `.Random.seed` are mutated in the caller's R session.
* All tests and examples run offline and respect `<= 2` CPU cores (`_R_CHECK_LIMIT_CORES_=true`). Live Docker daemon integration tests are guarded with `skip_on_cran()` and `skip_if_not(docker_available())`.
