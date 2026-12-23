#' rcapsule: Reproducibility Capsules and Multi-Target Containerization
#'
#' Full-stack computational reproducibility compiler and verifier for R
#' analysis repositories, Quarto manuscripts, R Markdown reports, R packages,
#' `targets` pipelines, and Shiny applications.
#'
#' @section Main Workflows:
#' - **Scan projects**: [scan_project()], [sysreqs_db()], [resolve_sysreqs()]
#' - **Compile & lint containers**: [compile_dockerfile()],
#'   [compile_compose()], [compile_apptainer()], [lint_container_spec()],
#'   [as_apptainer_spec()]
#' - **Cryptographic manifests, SBOM, FAIR archive & diffing**:
#'   [create_capsule_manifest()], [read_capsule_manifest()],
#'   [write_capsule_manifest()], [sign_manifest()],
#'   [verify_manifest_integrity()], [diff_capsules()], [export_sbom()],
#'   [validate_sbom()], [export_zenodo_metadata()], [export_rocrate()],
#'   [validate_rocrate()]
#' - **Isolated verification, build context, CI & studio**: [verify_capsule()],
#'   [verify_with_script()], [compare_artifacts()],
#'   [diagnose_reproducibility()], [render_certificate()],
#'   [stage_build_context()], [use_rcapsule_github_action()],
#'   [export_capsule_bundle()], [build_capsule()], [rcapsule_app()],
#'   [run_rcapsule_app()]
#'
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom rlang %||%
## usethis namespace: end
NULL
