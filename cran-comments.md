## Test environments

* Local macOS (aarch64-apple-darwin23), R 4.6.1 (`_R_CHECK_FORCE_SUGGESTS_=false _R_CHECK_LIMIT_CORES_=true R CMD check --as-cran`)
* GitHub Actions (5-platform matrix): `macos-latest` (release), `windows-latest` (release), `ubuntu-latest` (devel, release, oldrel-1)

## R CMD check results

0 errors | 0 warnings | 1 note (`New submission` only, plus local macOS HTML Tidy environment note when `tidy` is outdated)

Checked with:
- `testthat::test_local()`: `PASS 745 | FAIL 0 | WARN 0 | SKIP 1` (1 guarded live-Docker integration skip; includes 142 permanent regression assertions in `tests/testthat/test-peer-redteam.R`)
- `urlchecker::url_check()`: PASS (`0` issues across all 13 URLs)
- `spelling::spell_check_package()`: `0` misspellings
- `_R_CHECK_FORCE_SUGGESTS_=false _R_CHECK_LIMIT_CORES_=true R CMD check --as-cran` (full check including PDF manual, `README.md`/`NEWS.md` pandoc validation, and all 5 vignettes): `0 errors | 0 warnings | 1 package note` (`New submission` only)
- Source tarball `rcapsule_0.6.0.tar.gz`: 280.0 KiB

## Method References

There are no published statistical method papers describing the methods in this package. `rcapsule` implements original software engineering functionality for project dependency scanning, multi-target container recipe compilation, cryptographic provenance manifests, and CycloneDX 1.5 Software Bill of Materials generation and validation.

## CRAN Policy Compliance Notes

* Release version 0.6.0 (zero new `Imports` added; single-quoted software names and expanded acronyms in `DESCRIPTION`; full HTTPS URLs in `README.md`).
* All examples, tests, and vignettes write exclusively to `tempdir()`/`tempfile()` and clean up after themselves; no global options, `par()`, environment variables, or `.Random.seed` are mutated in the caller's R session.
* All `Suggests` package calls are guarded with `requireNamespace(..., quietly = TRUE)`.
* All tests and examples run offline and respect `<= 2` CPU cores (`_R_CHECK_LIMIT_CORES_=true`). Live Docker daemon integration tests are guarded with `skip_on_cran()` and `skip_if_not(docker_available())`.
