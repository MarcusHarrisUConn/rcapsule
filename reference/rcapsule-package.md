# rcapsule: Reproducibility Capsules and Multi-Target Containerization

Full-stack computational reproducibility compiler and verifier for R
analysis repositories, Quarto manuscripts, R Markdown reports, R
packages, `targets` pipelines, and Shiny applications.

## Main Workflows

- **Scan projects**:
  [`scan_project()`](https://marcusharrisphd.com/rcapsule/reference/scan_project.md),
  [`sysreqs_db()`](https://marcusharrisphd.com/rcapsule/reference/sysreqs_db.md),
  [`resolve_sysreqs()`](https://marcusharrisphd.com/rcapsule/reference/resolve_sysreqs.md)

- **Compile & lint containers**:
  [`compile_dockerfile()`](https://marcusharrisphd.com/rcapsule/reference/compile_dockerfile.md),
  [`compile_compose()`](https://marcusharrisphd.com/rcapsule/reference/compile_compose.md),
  [`compile_apptainer()`](https://marcusharrisphd.com/rcapsule/reference/compile_apptainer.md),
  [`lint_container_spec()`](https://marcusharrisphd.com/rcapsule/reference/lint_container_spec.md),
  [`as_apptainer_spec()`](https://marcusharrisphd.com/rcapsule/reference/as_apptainer_spec.md)

- **Cryptographic manifests, SBOM, FAIR archive & diffing**:
  [`create_capsule_manifest()`](https://marcusharrisphd.com/rcapsule/reference/create_capsule_manifest.md),
  [`read_capsule_manifest()`](https://marcusharrisphd.com/rcapsule/reference/read_capsule_manifest.md),
  [`write_capsule_manifest()`](https://marcusharrisphd.com/rcapsule/reference/write_capsule_manifest.md),
  [`sign_manifest()`](https://marcusharrisphd.com/rcapsule/reference/sign_manifest.md),
  [`verify_manifest_integrity()`](https://marcusharrisphd.com/rcapsule/reference/verify_manifest_integrity.md),
  [`diff_capsules()`](https://marcusharrisphd.com/rcapsule/reference/diff_capsules.md),
  [`export_sbom()`](https://marcusharrisphd.com/rcapsule/reference/export_sbom.md),
  [`validate_sbom()`](https://marcusharrisphd.com/rcapsule/reference/validate_sbom.md),
  [`export_zenodo_metadata()`](https://marcusharrisphd.com/rcapsule/reference/export_zenodo_metadata.md),
  [`export_rocrate()`](https://marcusharrisphd.com/rcapsule/reference/export_rocrate.md),
  [`validate_rocrate()`](https://marcusharrisphd.com/rcapsule/reference/validate_rocrate.md)

- **Isolated verification, build context, CI & studio**:
  [`verify_capsule()`](https://marcusharrisphd.com/rcapsule/reference/verify_capsule.md),
  [`verify_with_script()`](https://marcusharrisphd.com/rcapsule/reference/verify_with_script.md),
  [`compare_artifacts()`](https://marcusharrisphd.com/rcapsule/reference/compare_artifacts.md),
  [`diagnose_reproducibility()`](https://marcusharrisphd.com/rcapsule/reference/diagnose_reproducibility.md),
  [`render_certificate()`](https://marcusharrisphd.com/rcapsule/reference/render_certificate.md),
  [`stage_build_context()`](https://marcusharrisphd.com/rcapsule/reference/stage_build_context.md),
  [`use_rcapsule_github_action()`](https://marcusharrisphd.com/rcapsule/reference/use_rcapsule_github_action.md),
  [`export_capsule_bundle()`](https://marcusharrisphd.com/rcapsule/reference/export_capsule_bundle.md),
  [`build_capsule()`](https://marcusharrisphd.com/rcapsule/reference/build_capsule.md),
  [`rcapsule_app()`](https://marcusharrisphd.com/rcapsule/reference/rcapsule_app.md),
  [`run_rcapsule_app()`](https://marcusharrisphd.com/rcapsule/reference/run_rcapsule_app.md)

## See also

Useful links:

- <https://github.com/MarcusHarrisUConn/rcapsule>

- <https://marcusharrisphd.com/rcapsule/>

- Report bugs at <https://github.com/MarcusHarrisUConn/rcapsule/issues>

## Author

**Maintainer**: Marcus Harris <marcus.harris.uconn@gmail.com>
\[copyright holder\]

Authors:

- Marcus Harris <marcus.harris.uconn@gmail.com> \[copyright holder\]
