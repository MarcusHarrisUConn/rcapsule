# FAIR archival deposit exports (Zenodo, W3C RO-Crate 1.1), hardened build context staging,
# and GitHub Actions capsule verification workflow generator

# Infer MIME encodingFormat from file extension for RO-Crate 1.1 File entities
infer_mime_type <- function(path) {
  bn <- tolower(basename(path))
  if (bn == "dockerfile" || startsWith(bn, "dockerfile.")) return("text/x-dockerfile")
  if (grepl("\\.def$", bn)) return("text/plain")
  ext <- tolower(tools::file_ext(bn))
  switch(
    ext,
    r = "text/x-r",
    rmd = "text/markdown",
    qmd = "text/markdown",
    md = "text/markdown",
    csv = "text/csv",
    tsv = "text/tab-separated-values",
    json = "application/json",
    jsonld = "application/ld+json",
    yml = "application/yaml",
    yaml = "application/yaml",
    rds = "application/octet-stream",
    rda = "application/octet-stream",
    rdata = "application/octet-stream",
    html = "text/html",
    htm = "text/html",
    pdf = "application/pdf",
    png = "image/png",
    svg = "image/svg+xml",
    py = "text/x-python",
    stan = "text/plain",
    txt = "text/plain",
    "application/octet-stream"
  )
}

# Resolve manifest from NULL, file path, or rcapsule_manifest object
resolve_archive_manifest <- function(root, manifest = NULL) {
  real_root <- canonical_real_dir(root)
  if (is.character(manifest) && length(manifest) == 1L) {
    return(read_capsule_manifest(manifest))
  }
  if (is.null(manifest)) {
    default_mf <- file.path(real_root, "capsule.json")
    if (fs::file_exists(default_mf) && is_confined_existing_path(default_mf, real_root)) {
      return(read_capsule_manifest(default_mf))
    }
    return(create_capsule_manifest(real_root))
  }
  if (!inherits(manifest, "rcapsule_manifest")) {
    cli::cli_abort("{.arg manifest} must be an {.cls rcapsule_manifest} or path to capsule.json.")
  }
  manifest
}

# Normalize Zenodo creator definitions (character vector, person(), or list of lists)
normalize_zenodo_creators <- function(creators, root) {
  if (is.null(creators)) {
    # Attempt to read DESCRIPTION Authors@R / Author if available
    desc_path <- file.path(root, "DESCRIPTION")
    if (fs::file_exists(desc_path) && is_confined_existing_path(desc_path, canonical_real_dir(root))) {
      d_authors <- tryCatch({
        d <- desc::desc(file = desc_path)
        aus <- d$get_authors()
        if (length(aus) > 0L) {
          lapply(aus, function(p) {
            nm <- trimws(paste(c(p$family, p$given), collapse = ", "))
            if (!nzchar(nm)) nm <- format(p, include = c("given", "family"))
            list(name = sanitize_single_line_text(nm))
          })
        } else {
          NULL
        }
      }, error = function(e) NULL)
      if (!is.null(d_authors) && length(d_authors) > 0L) {
        return(unname(d_authors))
      }
    }
    return(list(list(name = "Research Capsule Maintainer")))
  }

  if (inherits(creators, "person")) {
    out <- lapply(creators, function(p) {
      nm <- trimws(paste(c(p$family, p$given), collapse = ", "))
      if (!nzchar(nm)) nm <- format(p, include = c("given", "family"))
      assert_no_control_chars(nm, arg = "creators")
      entry <- list(name = nm)
      if (!is.null(p$comment) && "ORCID" %in% names(p$comment)) {
        entry$orcid <- assert_no_control_chars(as.character(p$comment[["ORCID"]]), arg = "orcid")
      }
      entry
    })
    return(unname(out))
  }

  if (is.character(creators)) {
    if (length(creators) == 0L) {
      cli::cli_abort("{.arg creators} must contain at least one creator name when supplied.")
    }
    out <- lapply(creators, function(nm) {
      assert_no_control_chars(nm, arg = "creators")
      nm <- trimws(nm)
      if (!nzchar(nm)) {
        cli::cli_abort("Each entry in {.arg creators} must be a non-empty name.")
      }
      list(name = nm)
    })
    return(unname(out))
  }

  if (is.list(creators) && length(creators) > 0L) {
    out <- lapply(creators, function(item) {
      if (!is.list(item) || is.null(item$name)) {
        cli::cli_abort("Each element in {.arg creators} list must be a list containing a {.field name} field.")
      }
      nm <- assert_no_control_chars(as.character(item$name), arg = "creators")
      if (!nzchar(trimws(nm))) {
        cli::cli_abort("Creator {.field name} must be non-empty.")
      }
      entry <- list(name = trimws(nm))
      if (!is.null(item$affiliation) && nzchar(as.character(item$affiliation))) {
        entry$affiliation <- assert_no_control_chars(as.character(item$affiliation), arg = "affiliation")
      }
      if (!is.null(item$orcid) && nzchar(as.character(item$orcid))) {
        entry$orcid <- assert_no_control_chars(as.character(item$orcid), arg = "orcid")
      }
      entry
    })
    return(unname(out))
  }

  cli::cli_abort("{.arg creators} must be NULL, a character vector, a {.cls person} object, or a list of creator lists.")
}

#' Export Zenodo / OSF Archival Deposit Metadata (`.zenodo.json`)
#'
#' Generates a standards-compliant `.zenodo.json` archival metadata descriptor
#' suitable for Zenodo, Open Science Framework (OSF), and institutional
#' repository deposits. Automatically embeds the capsule identifier, R runtime
#' version, SHA-256 manifest content digest, detected scientific toolchains, and
#' software reproducibility keywords.
#'
#' @param path Path to the project root directory. Defaults to `"."`.
#' @param manifest Optional `rcapsule_manifest` object or path to
#'   `capsule.json`. If `NULL`, reads `file.path(path, "capsule.json")` when
#'   present or creates a fresh manifest via [create_capsule_manifest()].
#' @param title Optional deposit title. Defaults to
#'   `paste0(project_name, ": Reproducible Research Capsule")`.
#' @param creators Optional author specification: `NULL` (auto-detected from
#'   `DESCRIPTION` when present), a character vector of names (for example,
#'   `"Harris, Marcus"`), a [utils::person()] vector, or a list of named lists
#'   with `name` and optional `affiliation` and `orcid` fields.
#' @param license SPDX license identifier string (defaults to `"MIT"`).
#' @param keywords Optional character vector of additional deposit keywords
#'   merged with automatically derived reproducibility and toolchain keywords.
#' @param output Optional file path to write `.zenodo.json`. If `NULL`, returns
#'   the metadata object in memory.
#'
#' @return An S3 object of class `rcapsule_zenodo` with fields `metadata`
#'   (structured list), `json` (pretty UTF-8 JSON string), `path` (written path
#'   or `NULL`), `capsule_id`, `r_version`, and `content_digest`.
#' @export
#' @examples
#' tmp <- tempfile("rcapsule_zenodo_")
#' dir.create(tmp)
#' writeLines("x <- 1:5", file.path(tmp, "run.R"))
#' z <- export_zenodo_metadata(tmp, creators = "Harris, Marcus")
#' z
#' unlink(tmp, recursive = TRUE)
export_zenodo_metadata <- function(path = ".",
                                   manifest = NULL,
                                   title = NULL,
                                   creators = NULL,
                                   license = "MIT",
                                   keywords = character(),
                                   output = NULL) {
  root <- normalize_project_path(path, must_exist = TRUE)
  mf <- resolve_archive_manifest(root, manifest = manifest)

  proj_name <- sanitize_single_line_text(mf$project$name %||% basename(root))
  proj_type <- sanitize_single_line_text(mf$project$type %||% "analysis")
  r_ver <- sanitize_single_line_text(mf$environment$r_version %||% current_r_version())
  cap_id <- sanitize_single_line_text(mf$capsule_id %||% "unversioned")
  digest_hex <- sanitize_single_line_text(mf$integrity$content_digest %||% "")
  toolchains <- as.character(unlist(mf$environment$toolchains %||% list()))
  toolchains <- toolchains[nzchar(toolchains)]

  if (is.null(title)) {
    title_str <- paste0(proj_name, ": Reproducible Research Capsule")
  } else {
    title_str <- assert_no_control_chars(as.character(title), arg = "title")
    if (!nzchar(trimws(title_str))) {
      cli::cli_abort("{.arg title} must be a non-empty character string.")
    }
  }

  license_str <- assert_no_control_chars(as.character(license), arg = "license")
  if (!nzchar(trimws(license_str))) {
    cli::cli_abort("{.arg license} must be a non-empty SPDX license identifier.")
  }

  if (!is.character(keywords)) {
    cli::cli_abort("{.arg keywords} must be a character vector.")
  }
  for (kw in keywords) {
    assert_no_control_chars(kw, arg = "keywords")
  }

  creator_entries <- normalize_zenodo_creators(creators, root = root)
  auto_kw <- c("R", "reproducibility", "rcapsule", proj_type, paste0("R-", r_ver), toolchains)
  all_kw <- unique(c(auto_kw, trimws(keywords)))
  all_kw <- all_kw[nzchar(all_kw)]

  tc_desc <- if (length(toolchains) > 0L) paste(toolchains, collapse = ", ") else "Standard R"
  desc_text <- paste0(
    "Reproducible research capsule for '", proj_name, "' (", proj_type, " project). ",
    "Built with R ", r_ver, " (toolchains: ", tc_desc, "). ",
    "Capsule ID: ", cap_id, ". ",
    "Manifest SHA-256 content digest: ", digest_hex, "."
  )

  notes_parts <- c(
    paste0("rcapsule version: ", as.character(utils::packageVersion("rcapsule"))),
    paste0("capsule_id: ", cap_id),
    paste0("r_version: ", r_ver),
    paste0("manifest_sha256: ", digest_hex)
  )
  if (!is.null(mf$project$git$commit) && nzchar(as.character(mf$project$git$commit))) {
    notes_parts <- c(notes_parts, paste0("git_commit: ", sanitize_single_line_text(mf$project$git$commit)))
  }

  meta <- list(
    title = title_str,
    upload_type = "software",
    description = desc_text,
    creators = creator_entries,
    license = license_str,
    access_right = "open",
    version = cap_id,
    language = "eng",
    keywords = as_json_array(all_kw),
    notes = paste(notes_parts, collapse = "; ")
  )

  remote_url <- mf$project$git$remote %||% NULL
  if (!is.null(remote_url) && is.character(remote_url) && length(remote_url) == 1L &&
    grepl("\\Ahttps?://", remote_url, ignore.case = TRUE, perl = TRUE)) {
    meta$related_identifiers <- list(list(
      identifier = sanitize_git_remote_url(remote_url),
      relation = "isSupplementTo",
      scheme = "url"
    ))
  }

  json_text <- paste0(to_pretty_json(meta), "\n")
  written_path <- NULL
  if (!is.null(output)) {
    assert_no_control_chars(output, arg = "output")
    fs::dir_create(fs::path_dir(output))
    writeLines(enc2utf8(json_text), output, useBytes = TRUE)
    written_path <- as.character(fs::path_norm(output))
  }

  structure(
    list(
      metadata = meta,
      json = json_text,
      path = written_path,
      capsule_id = cap_id,
      r_version = r_ver,
      content_digest = digest_hex
    ),
    class = "rcapsule_zenodo"
  )
}

#' @export
as.character.rcapsule_zenodo <- function(x, ...) {
  x$json
}

#' @export
print.rcapsule_zenodo <- function(x, ...) {
  title_lbl <- as.character(x$metadata$title %||% "")
  lic_lbl <- as.character(x$metadata$license %||% "")
  n_cr <- length(x$metadata$creators)
  n_kw <- length(x$metadata$keywords)
  out_lbl <- if (is.null(x$path)) "<in memory>" else x$path
  cli::cli_h1("rcapsule Zenodo Deposit Metadata (.zenodo.json)")
  cli::cli_ul(c(
    "Title: {title_lbl}",
    "Capsule ID: {.val {x$capsule_id}} | R: {.val {x$r_version}} | License: {.val {lic_lbl}}",
    "Manifest SHA-256: {.val {substr(x$content_digest, 1L, 16L)}}...",
    "Creators: {.val {n_cr}} | Keywords: {.val {n_kw}}",
    "Output file: {out_lbl}"
  ))
  invisible(x)
}

# Build a Schema.org PropertyValue node for RO-Crate metadata
roc_prop_val <- function(name, value) {
  list(
    `@type` = "PropertyValue",
    name = as.character(name),
    value = as.character(value)
  )
}

#' Export a W3C RO-Crate 1.1 Research Object Descriptor (`ro-crate-metadata.json`)
#'
#' Generates a standards-compliant W3C RO-Crate 1.1 JSON-LD metadata graph
#' (`https://w3id.org/ro/crate/1.1`) describing a reproducible research capsule
#' and linking its source scripts, data inputs, generated output artifacts,
#' container recipes, provenance manifest (`capsule.json`), optional CycloneDX
#' 1.5 SBOM, and optional isolated verification audit record.
#'
#' @param path Path to the project root directory. Defaults to `"."`.
#' @param manifest Optional `rcapsule_manifest` object or path to
#'   `capsule.json`. If `NULL`, reads `file.path(path, "capsule.json")` when
#'   present or creates a fresh manifest via [create_capsule_manifest()].
#' @param sbom Optional `rcapsule_sbom` object from [export_sbom()] or path to
#'   a CycloneDX JSON file to link into the RO-Crate graph.
#' @param verification Optional `rcapsule_verification` object from
#'   [verify_capsule()] to record as a Schema.org `AssessAction` entity in the
#'   RO-Crate graph.
#' @param output Optional file path to write `ro-crate-metadata.json`. If
#'   `NULL`, returns the RO-Crate object in memory.
#'
#' @return An S3 object of class `rcapsule_rocrate` containing `crate`
#'   (structured JSON-LD list), `json` (pretty UTF-8 JSON-LD string), `path`
#'   (written path or `NULL`), `spec_version` (`"1.1"`), `capsule_id`,
#'   `n_entities`, and `n_parts`.
#' @export
#' @examples
#' tmp <- tempfile("rcapsule_rocrate_")
#' dir.create(tmp)
#' writeLines("write.csv(data.frame(x = 1:3), 'out.csv', row.names = FALSE)",
#'            file.path(tmp, "run.R"))
#' write.csv(data.frame(x = 1:3), file.path(tmp, "out.csv"), row.names = FALSE)
#' mf <- create_capsule_manifest(tmp, outputs = "out.csv", seed = 1L)
#' rc <- export_rocrate(tmp, manifest = mf)
#' validate_rocrate(rc)
#' unlink(tmp, recursive = TRUE)
export_rocrate <- function(path = ".",
                           manifest = NULL,
                           sbom = NULL,
                           verification = NULL,
                           output = NULL) {
  root <- normalize_project_path(path, must_exist = TRUE)
  mf <- resolve_archive_manifest(root, manifest = manifest)

  if (!is.null(verification) && !inherits(verification, "rcapsule_verification")) {
    cli::cli_abort("{.arg verification} must be an {.cls rcapsule_verification} object or NULL.")
  }

  sbom_obj <- NULL
  sbom_rel_id <- "sbom.cdx.json"
  if (!is.null(sbom)) {
    if (inherits(sbom, "rcapsule_sbom")) {
      sbom_obj <- sbom
      if (!is.null(sbom$path)) {
        sbom_rel_id <- basename(sbom$path)
      }
    } else if (is.character(sbom) && length(sbom) == 1L && fs::file_exists(sbom)) {
      raw_sb <- jsonlite::read_json(sbom, simplifyVector = FALSE)
      sbom_obj <- list(
        bom = raw_sb,
        serial_number = raw_sb$serialNumber %||% "",
        json = paste(readLines(sbom, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
      )
      sbom_rel_id <- basename(sbom)
    } else {
      cli::cli_abort("{.arg sbom} must be an {.cls rcapsule_sbom} object, existing JSON file path, or NULL.")
    }
  }

  proj_name <- sanitize_single_line_text(mf$project$name %||% basename(root))
  proj_type <- sanitize_single_line_text(mf$project$type %||% "analysis")
  r_ver <- sanitize_single_line_text(mf$environment$r_version %||% current_r_version())
  cap_id <- sanitize_single_line_text(mf$capsule_id %||% "unversioned")
  digest_hex <- sanitize_single_line_text(mf$integrity$content_digest %||% "")
  toolchains <- as.character(unlist(mf$environment$toolchains %||% list()))
  toolchains <- toolchains[nzchar(toolchains)]
  pub_date <- as.character(mf$created_at %||% utc_now_iso())

  graph <- list()
  seen_ids <- character()
  part_ids <- character()

  add_node <- function(node, is_part = FALSE) {
    nid <- as.character(node[["@id"]])
    if (nid %in% seen_ids) return(invisible(NULL))
    seen_ids <<- c(seen_ids, nid)
    graph[[length(graph) + 1L]] <<- node
    if (isTRUE(is_part)) {
      part_ids <<- unique(c(part_ids, nid))
    }
    invisible(NULL)
  }

  # Helper to append File entities from manifest artifact records
  add_artifact_files <- function(records, role_label) {
    if (is.null(records) || length(records) == 0L) return(invisible(NULL))
    for (rec in records) {
      if (!is.list(rec) || is.null(rec$path)) next
      rel_p <- assert_safe_manifest_rel_path(as.character(rec$path), arg = paste0(role_label, " artifact"))
      node <- list(
        `@id` = rel_p,
        `@type` = "File",
        name = basename(rel_p),
        description = paste0("Capsule ", role_label, " artifact: ", rel_p),
        encodingFormat = infer_mime_type(rel_p)
      )
      if (!is.null(rec$bytes) && is.numeric(rec$bytes)) {
        node$contentSize <- as.character(as.integer(rec$bytes))
      }
      if (!is.null(rec$sha256) && nzchar(as.character(rec$sha256))) {
        node$sha256 <- as.character(rec$sha256)
      }
      add_node(node, is_part = TRUE)
    }
  }

  # Build File entities first so we know exact hasPart references for Root Data Entity
  add_artifact_files(mf$artifacts$inputs, "input")
  add_artifact_files(mf$artifacts$scripts, "script")
  add_artifact_files(mf$artifacts$containers, "container recipe")
  add_artifact_files(mf$artifacts$outputs, "output")

  # Always link capsule.json provenance manifest as a File part
  add_node(list(
    `@id` = "capsule.json",
    `@type` = "File",
    name = "capsule.json",
    description = paste0("Cryptographic provenance manifest for capsule ", cap_id),
    encodingFormat = "application/json",
    sha256 = digest_hex
  ), is_part = TRUE)

  # Optional CycloneDX 1.5 SBOM entity
  if (!is.null(sbom_obj)) {
    sb_id <- assert_safe_manifest_rel_path(sbom_rel_id, arg = "sbom filename")
    sb_node <- list(
      `@id` = sb_id,
      `@type` = "File",
      name = basename(sb_id),
      description = "CycloneDX 1.5 Software Bill of Materials (SBOM)",
      encodingFormat = "application/vnd.cyclonedx+json",
      sha256 = sha256_string(sbom_obj$json)
    )
    if (!is.null(sbom_obj$serial_number) && nzchar(as.character(sbom_obj$serial_number))) {
      sb_node$identifier <- as.character(sbom_obj$serial_number)
    }
    add_node(sb_node, is_part = TRUE)
  }

  # SoftwareApplication node for rcapsule tool
  tool_id <- "#rcapsule-software"
  pkg_ver <- as.character(utils::packageVersion("rcapsule"))
  add_node(list(
    `@id` = tool_id,
    `@type` = "SoftwareApplication",
    name = "rcapsule",
    softwareVersion = pkg_ver,
    url = "https://github.com/MarcusHarrisUConn/rcapsule"
  ), is_part = FALSE)

  # Optional Verification AssessAction entity
  if (!is.null(verification)) {
    ver_id <- paste0("#verification-", sanitize_slug(verification$capsule_id %||% cap_id))
    ver_status <- if (isTRUE(verification$passed)) "CompletedActionStatus" else "FailedActionStatus"
    n_out <- if (is.data.frame(verification$output_checks)) nrow(verification$output_checks) else 0L
    n_ok <- if (is.data.frame(verification$output_checks)) sum(verification$output_checks$passed) else 0L
    add_node(list(
      `@id` = ver_id,
      `@type` = "AssessAction",
      name = paste0("Isolated Reproducibility Verification (", verification$status, ")"),
      description = paste0(
        "Executed via ", verification$runner, " runner in ", verification$duration_sec,
        "s; verified ", n_ok, "/", n_out, " outputs."
      ),
      actionStatus = ver_status,
      startTime = as.character(verification$verified_at %||% utc_now_iso()),
      object = list(`@id` = "./"),
      instrument = list(`@id` = tool_id)
    ), is_part = FALSE)
  }

  # Build Metadata Descriptor + Root Data Entity at the start of @graph per W3C RO-Crate 1.1
  meta_descriptor <- list(
    `@id` = "ro-crate-metadata.json",
    `@type` = "CreativeWork",
    conformsTo = list(`@id` = "https://w3id.org/ro/crate/1.1"),
    about = list(`@id` = "./")
  )

  root_props <- list(
    roc_prop_val("rcapsule:capsule_id", cap_id),
    roc_prop_val("rcapsule:project_type", proj_type),
    roc_prop_val("rcapsule:r_version", r_ver),
    roc_prop_val("rcapsule:content_digest", digest_hex)
  )
  if (length(toolchains) > 0L) {
    root_props[[length(root_props) + 1L]] <- roc_prop_val("rcapsule:toolchains", paste(toolchains, collapse = ","))
  }

  root_dataset <- list(
    `@id` = "./",
    `@type` = "Dataset",
    name = proj_name,
    description = paste0(
      "Reproducible R research capsule (", proj_type, ", R ", r_ver, ", capsule ID ", cap_id, ")."
    ),
    datePublished = pub_date,
    identifier = cap_id,
    license = list(`@id` = "https://spdx.org/licenses/MIT.html"),
    hasPart = lapply(part_ids, function(pid) list(`@id` = pid)),
    additionalProperty = unname(root_props)
  )

  full_graph <- c(list(meta_descriptor, root_dataset), graph)
  crate <- list(
    `@context` = "https://w3id.org/ro/crate/1.1/context",
    `@graph` = unname(full_graph)
  )

  json_text <- paste0(to_pretty_json(crate), "\n")
  written_path <- NULL
  if (!is.null(output)) {
    assert_no_control_chars(output, arg = "output")
    fs::dir_create(fs::path_dir(output))
    writeLines(enc2utf8(json_text), output, useBytes = TRUE)
    written_path <- as.character(fs::path_norm(output))
  }

  structure(
    list(
      crate = crate,
      json = json_text,
      path = written_path,
      spec_version = "1.1",
      capsule_id = cap_id,
      n_entities = length(full_graph),
      n_parts = length(part_ids)
    ),
    class = "rcapsule_rocrate"
  )
}

#' @export
as.character.rcapsule_rocrate <- function(x, ...) {
  x$json
}

#' @export
print.rcapsule_rocrate <- function(x, ...) {
  out_lbl <- if (is.null(x$path)) "<in memory>" else x$path
  cli::cli_h1("rcapsule W3C RO-Crate {x$spec_version} Research Object")
  cli::cli_ul(c(
    "Capsule ID: {.val {x$capsule_id}}",
    "Graph entities: {.val {x$n_entities}} | Linked file parts: {.val {x$n_parts}}",
    "Output file: {out_lbl}"
  ))
  invisible(x)
}

#' Validate a W3C RO-Crate 1.1 Metadata Document
#'
#' Validates an `rcapsule_rocrate` object, a parsed JSON-LD list, or a path to
#' `ro-crate-metadata.json` against W3C RO-Crate 1.1 context, metadata
#' descriptor, Root Data Entity, unique `@id`, ISO-8601 date, and internal
#' referential integrity rules.
#'
#' @param rocrate An `rcapsule_rocrate` object from [export_rocrate()], a
#'   parsed JSON-LD list, or a file path to `ro-crate-metadata.json`.
#'
#' @return An S3 object of class `rcapsule_rocrate_validation` containing
#'   `valid` (logical), `spec_version`, `n_entities`, `n_parts`, `n_errors`,
#'   and `issues` (a tibble with columns `rule`, `severity`, `path`, and
#'   `message`).
#' @export
#' @examples
#' tmp <- tempfile("rcapsule_rocrate_val_")
#' dir.create(tmp)
#' writeLines("x <- 1", file.path(tmp, "run.R"))
#' rc <- export_rocrate(tmp)
#' val <- validate_rocrate(rc)
#' val$valid
#' unlink(tmp, recursive = TRUE)
validate_rocrate <- function(rocrate) {
  doc <- if (inherits(rocrate, "rcapsule_rocrate")) {
    rocrate$crate
  } else if (is.character(rocrate) && length(rocrate) == 1L) {
    if (!fs::file_exists(rocrate)) {
      cli::cli_abort("RO-Crate metadata file does not exist: {.path {rocrate}}.")
    }
    tryCatch(
      jsonlite::read_json(rocrate, simplifyVector = FALSE),
      error = function(e) {
        emsg <- conditionMessage(e)
        cli::cli_abort("Failed to parse RO-Crate JSON-LD: {emsg}")
      }
    )
  } else if (is.list(rocrate)) {
    rocrate
  } else {
    cli::cli_abort("{.arg rocrate} must be an {.cls rcapsule_rocrate} object, list, or JSON file path.")
  }

  issues <- list()
  add_issue <- function(rule, path, message, severity = "error") {
    issues[[length(issues) + 1L]] <<- list(
      rule = rule,
      severity = severity,
      path = path,
      message = message
    )
  }

  # ROC001: @context must reference RO-Crate 1.1 context
  ctx <- doc[["@context"]]
  ctx_vals <- as.character(unlist(ctx %||% character()))
  has_roc_ctx <- any(grepl("\\Ahttps://w3id\\.org/ro/crate/1\\.1/context\\z", ctx_vals, perl = TRUE))
  if (!has_roc_ctx) {
    add_issue("ROC001", "@context", "@context must reference 'https://w3id.org/ro/crate/1.1/context'.")
  }

  # ROC002 & ROC003: @graph must be non-empty list of objects with unique @id and non-empty @type
  graph <- doc[["@graph"]]
  n_entities <- 0L
  n_parts <- 0L
  node_map <- list()
  declared_ids <- character()

  if (!is.list(graph) || length(graph) == 0L) {
    add_issue("ROC002", "@graph", "@graph must be a non-empty JSON array of JSON-LD entity objects.")
  } else {
    n_entities <- length(graph)
    for (i in seq_along(graph)) {
      node <- graph[[i]]
      npath <- paste0("@graph[", i, "]")
      if (!is.list(node)) {
        add_issue("ROC002", npath, "Graph entity must be a JSON object.")
        next
      }
      nid <- node[["@id"]]
      if (!is.character(nid) || length(nid) != 1L || is.na(nid) || !nzchar(nid) ||
        grepl("[\\x00-\\x1f\\x7f]", nid, perl = TRUE)) {
        add_issue("ROC002", paste0(npath, ".@id"), "Entity '@id' must be a non-empty string without control characters.")
        next
      }
      if (nid %in% declared_ids) {
        add_issue("ROC003", paste0(npath, ".@id"), paste0("Duplicate '@id' detected in @graph: '", nid, "'."))
      } else {
        declared_ids <- c(declared_ids, nid)
        node_map[[nid]] <- node
      }

      ntype <- as.character(unlist(node[["@type"]] %||% character()))
      if (length(ntype) == 0L || !any(nzchar(ntype))) {
        add_issue("ROC002", paste0(npath, ".@type"), paste0("Entity '", nid, "' must declare a non-empty '@type'."))
      }
    }
  }

  # ROC004 & ROC005: RO-Crate Metadata File Descriptor entity
  meta_node <- node_map[["ro-crate-metadata.json"]] %||% node_map[["ro-crate-metadata.jsonld"]]
  root_id <- NULL
  if (is.null(meta_node)) {
    add_issue("ROC004", "@graph", "Missing RO-Crate metadata descriptor entity ('ro-crate-metadata.json').")
  } else {
    mtypes <- as.character(unlist(meta_node[["@type"]] %||% character()))
    if (!("CreativeWork" %in% mtypes)) {
      add_issue("ROC004", "ro-crate-metadata.json.@type", "Metadata descriptor '@type' must include 'CreativeWork'.")
    }
    conf <- meta_node$conformsTo
    conf_id <- if (is.list(conf)) as.character(conf[["@id"]] %||% "") else ""
    if (length(conf_id) != 1L || !grepl("\\Ahttps://w3id\\.org/ro/crate/1\\.1\\z", conf_id, perl = TRUE)) {
      add_issue("ROC005", "ro-crate-metadata.json.conformsTo", "Metadata descriptor must conform to 'https://w3id.org/ro/crate/1.1'.")
    }
    about <- meta_node$about
    if (!is.list(about) || !is.character(about[["@id"]]) || length(about[["@id"]]) != 1L || !nzchar(about[["@id"]])) {
      add_issue("ROC005", "ro-crate-metadata.json.about", "Metadata descriptor must reference Root Data Entity via 'about.@id'.")
    } else {
      root_id <- about[["@id"]]
    }
  }

  # ROC006, ROC007, ROC008: Root Data Entity validation & hasPart integrity
  if (!is.null(root_id)) {
    root_node <- node_map[[root_id]]
    if (is.null(root_node)) {
      add_issue("ROC006", "ro-crate-metadata.json.about", paste0("Root Data Entity '", root_id, "' not found in @graph."))
    } else {
      rtypes <- as.character(unlist(root_node[["@type"]] %||% character()))
      if (!("Dataset" %in% rtypes)) {
        add_issue("ROC006", paste0(root_id, ".@type"), "Root Data Entity '@type' must include 'Dataset'.")
      }
      rname <- root_node$name
      if (!is.character(rname) || length(rname) != 1L || is.na(rname) || !nzchar(trimws(rname))) {
        add_issue("ROC006", paste0(root_id, ".name"), "Root Data Entity must define a non-empty 'name'.")
      }
      rdesc <- root_node$description
      if (!is.character(rdesc) || length(rdesc) != 1L || is.na(rdesc) || !nzchar(trimws(rdesc))) {
        add_issue("ROC006", paste0(root_id, ".description"), "Root Data Entity must define a non-empty 'description'.")
      }
      rdate <- root_node$datePublished
      if (!is.character(rdate) || length(rdate) != 1L || is.na(rdate) ||
        grepl("[\\x00-\\x1f\\x7f]", rdate, perl = TRUE) ||
        !grepl("\\A\\d{4}-\\d{2}-\\d{2}(?:T\\d{2}:\\d{2}:\\d{2}(?:\\.\\d+)?(?:Z|[+-]\\d{2}:?\\d{2})?)?\\z", rdate, perl = TRUE)) {
        add_issue("ROC007", paste0(root_id, ".datePublished"), "Root Data Entity 'datePublished' must be an ISO-8601 date or timestamp.")
      }

      parts <- root_node$hasPart
      if (!is.null(parts)) {
        if (!is.list(parts)) {
          add_issue("ROC008", paste0(root_id, ".hasPart"), "'hasPart' must be a JSON array of {'@id': ...} references.")
        } else {
          n_parts <- length(parts)
          for (j in seq_along(parts)) {
            pref <- parts[[j]]
            ppath <- paste0(root_id, ".hasPart[", j, "]")
            if (!is.list(pref) || !is.character(pref[["@id"]]) || length(pref[["@id"]]) != 1L || !nzchar(pref[["@id"]])) {
              add_issue("ROC008", ppath, "Each 'hasPart' entry must be an object with a non-empty '@id'.")
            } else if (!(pref[["@id"]] %in% declared_ids)) {
              add_issue("ROC008", ppath, paste0("Unresolved 'hasPart' reference: '", pref[["@id"]], "'."))
            }
          }
        }
      }
    }
  }

  # ROC009: Check internal object/instrument/result references across all nodes
  for (nid in declared_ids) {
    node <- node_map[[nid]]
    for (fld in c("object", "instrument", "result")) {
      ref_val <- node[[fld]]
      if (is.list(ref_val) && !is.null(ref_val[["@id"]])) {
        target_id <- as.character(ref_val[["@id"]])
        if (length(target_id) == 1L && !grepl("\\Ahttps?://", target_id, ignore.case = TRUE, perl = TRUE)) {
          if (!(target_id %in% declared_ids)) {
            add_issue("ROC009", paste0(nid, ".", fld), paste0("Unresolved internal reference '", target_id, "'."))
          }
        }
      }
    }
  }

  issues_tbl <- if (length(issues) > 0L) {
    tibble::tibble(
      rule = vapply(issues, `[[`, character(1L), "rule"),
      severity = vapply(issues, `[[`, character(1L), "severity"),
      path = vapply(issues, `[[`, character(1L), "path"),
      message = vapply(issues, `[[`, character(1L), "message")
    )
  } else {
    tibble::tibble(
      rule = character(),
      severity = character(),
      path = character(),
      message = character()
    )
  }

  n_errors <- sum(issues_tbl$severity == "error")
  structure(
    list(
      valid = n_errors == 0L,
      spec_version = "1.1",
      n_entities = n_entities,
      n_parts = n_parts,
      n_errors = n_errors,
      issues = issues_tbl
    ),
    class = "rcapsule_rocrate_validation"
  )
}

#' @export
print.rcapsule_rocrate_validation <- function(x, ...) {
  badge <- if (isTRUE(x$valid)) "VALID" else "INVALID"
  cli::cli_h1("W3C RO-Crate {x$spec_version} Validation: {badge}")
  cli::cli_ul(c(
    "Entities: {.val {x$n_entities}} | Linked parts: {.val {x$n_parts}} | Errors: {.val {x$n_errors}}"
  ))
  if (nrow(x$issues) > 0L) {
    for (i in seq_len(nrow(x$issues))) {
      line_msg <- paste0("[", x$issues$rule[[i]], "] ", x$issues$path[[i]], ": ", x$issues$message[[i]])
      cli::cli_alert_danger("{line_msg}")
    }
  }
  invisible(x)
}

# Detect whether a project-relative path represents a sensitive secret/credential file
is_secret_context_path <- function(rel) {
  rel_norm <- gsub("\\\\", "/", as.character(rel))
  bn <- tolower(basename(rel_norm))
  segs <- tolower(strsplit(rel_norm, "/", fixed = TRUE)[[1L]])

  if (any(segs %in% c(".aws", ".ssh", ".gnupg", ".kube"))) return(TRUE)
  if (bn %in% c(
    ".renviron", ".env", ".netrc", ".npmrc", ".pypirc", ".htpasswd", ".pgpass",
    "id_rsa", "id_rsa.pub", "id_ed25519", "id_ed25519.pub", "id_ecdsa", "id_dsa",
    "credentials.json", "secrets.json", "secret.json", "secrets.yml", "secrets.yaml",
    "secret.yml", "secret.yaml"
  )) {
    return(TRUE)
  }
  if (grepl("\\A\\.(renviron|env)\\.", bn, perl = TRUE)) return(TRUE)
  if (grepl("\\.(pem|key|p12|pfx|jks|keystore|kdbx)\\z", bn, perl = TRUE)) return(TRUE)
  FALSE
}

# Detect whether a .git/config file embeds plaintext HTTP(S) or SSH credentials
git_config_has_embedded_token <- function(abs_path) {
  if (!fs::file_exists(abs_path)) return(FALSE)
  lines <- tryCatch(readLines(abs_path, warn = FALSE, encoding = "UTF-8"), error = function(e) character())
  any(grepl("https?://[^/\\s'\"]+@|://[^:/\\s'\"]+:[^@/\\s'\"]+@", lines, ignore.case = TRUE, perl = TRUE))
}

# Detect whether a .Rprofile contains hardcoded credential patterns
rprofile_has_hardcoded_secret <- function(abs_path) {
  if (!fs::file_exists(abs_path)) return(FALSE)
  hz <- tryCatch(inspect_rprofile_hazards(abs_path), error = function(e) tibble::tibble(hazard = character()))
  nrow(hz) > 0L && any(hz$hazard == "secret_in_rprofile")
}

# Hardened .dockerignore contents generated by stage_build_context()
default_hardened_dockerignore <- function() {
  c(
    "# Hardened .dockerignore generated by rcapsule",
    ".git",
    ".git/",
    ".gitignore",
    ".Renviron",
    ".Renviron.*",
    ".env",
    ".env.*",
    "*.pem",
    "*.key",
    "*.p12",
    "*.pfx",
    "*.jks",
    "*.kdbx",
    "id_rsa*",
    "id_ed25519*",
    "id_ecdsa*",
    "id_dsa*",
    ".netrc",
    ".npmrc",
    ".pypirc",
    ".pgpass",
    ".aws/",
    ".ssh/",
    ".gnupg/",
    ".kube/",
    "credentials.json",
    "secrets.json",
    "secrets.yml",
    "secrets.yaml",
    ".Rhistory",
    ".RData",
    ".Rproj.user/",
    "renv/library/",
    "renv/staging/",
    "renv/local/",
    "node_modules/",
    "__pycache__/",
    ".rcapsule_home/",
    ".rcapsule_cache/",
    "docs/",
    "*.tar.gz",
    ".DS_Store",
    "Thumbs.db"
  )
}

#' Stage a Hardened, Secret-Scrubbed Container Build Context
#'
#' Copies a clean, deterministic subset of project files into `out_dir` ready
#' for `docker build` or `apptainer build`, writes a hardened `.dockerignore`,
#' and enforces strict secret scrubbing and symlink-escape confinement. Secret
#' files (`.Renviron`, `.env`, `.env.*`, `*.pem`, `*.key`, `id_rsa`, `.netrc`,
#' `.git/config` with embedded credentials, `.Rprofile` with hardcoded secrets)
#' and external symlinks are automatically excluded during directory staging and
#' explicitly refused if requested in `include`.
#'
#' @param path Path to the source project root directory. Defaults to `"."`.
#' @param out_dir Destination directory for the staged container build context.
#' @param include Optional character vector of project-relative file or
#'   directory paths to stage. If `NULL` (default), stages all clean project
#'   files while excluding secrets, VCS directories, caches, and external
#'   symlinks.
#' @param exclude_secrets Logical; if `TRUE` (default), scrubs/refuses secret
#'   and credential files, `.git/config` with embedded tokens, and `.Rprofile`
#'   containing hardcoded secrets.
#' @param overwrite Logical; if `FALSE` (default), aborts when `out_dir` already
#'   exists and is non-empty.
#'
#' @return An S3 object of class `rcapsule_build_context` containing
#'   `source_dir`, `out_dir`, `staged_files`, `n_staged`, `excluded_secrets`,
#'   `excluded_symlinks`, `dockerignore_path`, and `sha256_manifest`.
#' @export
#' @examples
#' src <- tempfile("rcapsule_ctx_src_")
#' dst <- tempfile("rcapsule_ctx_dst_")
#' dir.create(src)
#' writeLines("x <- 1", file.path(src, "run.R"))
#' writeLines("OPENAI_API_KEY=secret", file.path(src, ".env"))
#' ctx <- stage_build_context(src, out_dir = dst)
#' ctx
#' unlink(c(src, dst), recursive = TRUE)
stage_build_context <- function(path = ".",
                                out_dir,
                                include = NULL,
                                exclude_secrets = TRUE,
                                overwrite = FALSE) {
  root <- normalize_project_path(path, must_exist = TRUE)
  real_root <- canonical_real_dir(root)

  if (missing(out_dir) || !is.character(out_dir) || length(out_dir) != 1L || is.na(out_dir) || !nzchar(out_dir)) {
    cli::cli_abort("{.arg out_dir} must be a non-empty directory path.")
  }
  assert_no_control_chars(out_dir, arg = "out_dir")

  out_abs <- as.character(fs::path_norm(fs::path_abs(out_dir)))
  if (fs::dir_exists(out_abs) || fs::file_exists(out_abs)) {
    if (isTRUE(fs::is_link(out_abs))) {
      cli::cli_abort("Refusing to stage build context into a symbolic link: {.path {out_dir}}.")
    }
    real_existing_out <- canonical_real_dir(out_abs)
    if (identical(real_existing_out, real_root)) {
      cli::cli_abort("{.arg out_dir} cannot be the same directory as source {.arg path}.")
    }
    if (!isTRUE(overwrite)) {
      existing_entries <- tryCatch(fs::dir_ls(out_abs, all = TRUE), error = function(e) character())
      if (length(existing_entries) > 0L || fs::file_exists(out_abs) && !fs::dir_exists(out_abs)) {
        cli::cli_abort(
          "Destination {.path {out_dir}} already exists and is non-empty. Set {.code overwrite = TRUE} to replace it."
        )
      }
    } else {
      unlink(out_abs, recursive = TRUE, force = TRUE)
    }
  }

  fs::dir_create(out_abs)
  real_out <- canonical_real_dir(out_abs)
  out_inside_root_prefix <- if (path_is_within_root(real_out, real_root) && !identical(real_out, real_root)) {
    paste0(rel_path(real_out, real_root), "/")
  } else {
    NULL
  }

  staged_files <- character()
  excluded_secrets <- character()
  excluded_symlinks <- character()

  # Non-secret build/VCS noise directories skipped in automatic directory mode
  skip_dirs <- c(".git", "renv/library", "renv/staging", "renv/local", "node_modules", "__pycache__", ".Rproj.user", ".rcapsule_home", ".rcapsule_cache")

  if (!is.null(include)) {
    if (!is.character(include) || length(include) == 0L) {
      cli::cli_abort("{.arg include} must be NULL or a non-empty character vector of project-relative paths.")
    }
    # Expand explicitly requested paths strictly enforcing confinement and refusing secrets
    candidates <- character()
    for (inc in include) {
      assert_no_control_chars(inc, arg = "include")
      if (fs::is_absolute_path(inc)) {
        resolved <- assert_confined_path(inc, root = real_root, must_exist = TRUE, arg = "include")
      } else {
        resolved <- assert_confined_path(inc, root = real_root, must_exist = TRUE, arg = "include")
      }
      if (fs::dir_exists(resolved)) {
        sub_files <- tryCatch(fs::dir_ls(resolved, recurse = TRUE, all = TRUE, type = "any"), error = function(e) character())
        for (sf in sub_files) {
          sf_chr <- as.character(sf)
          if (isTRUE(fs::is_link(sf_chr))) {
            if (!is_confined_existing_path(sf_chr, real_root)) {
              cli::cli_abort("Refusing symlink escaping project root in {.arg include}: {.path {sf_chr}}.")
            }
          }
          if (fs::is_file(sf_chr)) {
            candidates <- c(candidates, rel_path(sf_chr, real_root))
          }
        }
      } else {
        candidates <- c(candidates, rel_path(resolved, real_root))
      }
    }
    candidates <- sort(unique(candidates))

    for (rel in candidates) {
      rel <- assert_safe_manifest_rel_path(rel, arg = "include")
      src_abs <- assert_confined_path(rel, root = real_root, must_exist = TRUE, arg = "include")
      if (isTRUE(exclude_secrets)) {
        if (is_secret_context_path(rel)) {
          cli::cli_abort("Refusing to stage secret/credential file into container build context: {.path {rel}}.")
        }
        if (identical(tolower(rel), ".git/config") && git_config_has_embedded_token(src_abs)) {
          cli::cli_abort("Refusing to stage {.path .git/config} containing embedded credentials into build context.")
        }
        if (identical(basename(rel), ".Rprofile") && rprofile_has_hardcoded_secret(src_abs)) {
          cli::cli_abort("Refusing to stage {.path {rel}} containing hardcoded secrets into build context.")
        }
      }
      dst_abs <- assert_confined_path(rel, root = real_out, must_exist = FALSE, arg = "staged file")
      fs::dir_create(fs::path_dir(dst_abs))
      fs::file_copy(src_abs, dst_abs, overwrite = TRUE)
      staged_files <- unique(c(staged_files, rel))
    }
  } else {
    # Automatic directory staging: inspect .git/config for embedded tokens first so it is audited
    git_cfg <- file.path(real_root, ".git", "config")
    if (isTRUE(exclude_secrets) && fs::file_exists(git_cfg) && is_confined_existing_path(git_cfg, real_root)) {
      if (git_config_has_embedded_token(git_cfg)) {
        excluded_secrets <- unique(c(excluded_secrets, ".git/config"))
      }
    }

    all_entries <- tryCatch(
      fs::dir_ls(real_root, recurse = TRUE, all = TRUE, type = "any"),
      error = function(e) character()
    )
    for (entry in as.character(all_entries)) {
      rel <- rel_path(entry, real_root)
      if (!nzchar(rel) || identical(rel, ".")) next
      if (!is.null(out_inside_root_prefix) &&
        (identical(paste0(rel, "/"), out_inside_root_prefix) || startsWith(rel, out_inside_root_prefix))) {
        next
      }

      # Skip .git and build/cache trees
      in_skip_dir <- any(vapply(skip_dirs, function(sd) {
        identical(rel, sd) || startsWith(rel, paste0(sd, "/"))
      }, logical(1L)))
      if (in_skip_dir) next

      # Check symlinks strictly before following
      if (isTRUE(fs::is_link(entry))) {
        if (!is_confined_existing_path(entry, real_root)) {
          excluded_symlinks <- unique(c(excluded_symlinks, rel))
          next
        }
      }

      if (!isTRUE(tryCatch(fs::is_file(entry), error = function(e) FALSE))) {
        next
      }

      if (isTRUE(exclude_secrets)) {
        if (is_secret_context_path(rel)) {
          excluded_secrets <- unique(c(excluded_secrets, rel))
          next
        }
        if (identical(basename(rel), ".Rprofile") && rprofile_has_hardcoded_secret(entry)) {
          excluded_secrets <- unique(c(excluded_secrets, rel))
          next
        }
      }

      # Skip .Rhistory / .RData / .DS_Store / Thumbs.db
      if (basename(rel) %in% c(".Rhistory", ".RData", ".DS_Store", "Thumbs.db")) next

      src_abs <- assert_confined_path(rel, root = real_root, must_exist = TRUE, arg = "source file")
      dst_abs <- assert_confined_path(rel, root = real_out, must_exist = FALSE, arg = "staged file")
      fs::dir_create(fs::path_dir(dst_abs))
      fs::file_copy(src_abs, dst_abs, overwrite = TRUE)
      staged_files <- unique(c(staged_files, rel))
    }
  }

  # Write hardened .dockerignore inside out_dir
  di_path <- file.path(real_out, ".dockerignore")
  writeLines(default_hardened_dockerignore(), di_path, useBytes = TRUE)
  staged_files <- sort(unique(c(staged_files, ".dockerignore")))

  sha_vec <- vapply(staged_files, function(rel) {
    sha256_file(file.path(real_out, rel))
  }, character(1L))

  structure(
    list(
      source_dir = real_root,
      out_dir = real_out,
      staged_files = staged_files,
      n_staged = length(staged_files),
      excluded_secrets = sort(unique(excluded_secrets)),
      excluded_symlinks = sort(unique(excluded_symlinks)),
      dockerignore_path = di_path,
      sha256_manifest = sha_vec
    ),
    class = "rcapsule_build_context"
  )
}

#' @export
print.rcapsule_build_context <- function(x, ...) {
  cli::cli_h1("rcapsule Hardened Build Context")
  cli::cli_ul(c(
    "Source: {.path {x$source_dir}}",
    "Staged directory: {.path {x$out_dir}}",
    "Staged files: {.val {x$n_staged}} (including hardened .dockerignore)",
    "Scrubbed secret files: {.val {length(x$excluded_secrets)}}",
    "Blocked external symlinks: {.val {length(x$excluded_symlinks)}}"
  ))
  invisible(x)
}

#' Generate a GitHub Actions Capsule Verification Workflow
#'
#' Writes a ready-to-use `.github/workflows/rcapsule-verify.yaml` workflow into
#' `path` that replays and verifies the reproducibility capsule in an isolated
#' sandbox on every push and pull request, exports and validates a CycloneDX
#' 1.5 SBOM, renders HTML and Markdown verification certificates, and uploads
#' them as CI build artifacts.
#'
#' @param path Path to the project root directory. Defaults to `"."`.
#' @param entrypoint Optional project-relative runnable entrypoint override
#'   (for example, `"run.R"`). If `NULL`, the workflow uses the entrypoint
#'   recorded in `capsule.json` or auto-detected by [scan_project()].
#' @param overwrite Logical; if `FALSE` (default), aborts when
#'   `.github/workflows/rcapsule-verify.yaml` already exists.
#'
#' @return An S3 object of class `rcapsule_github_action` containing `path`,
#'   `content`, `lines`, and `entrypoint`.
#' @export
#' @examples
#' tmp <- tempfile("rcapsule_gha_")
#' dir.create(tmp)
#' writeLines("x <- 1", file.path(tmp, "run.R"))
#' wf <- use_rcapsule_github_action(tmp, entrypoint = "run.R")
#' wf
#' unlink(tmp, recursive = TRUE)
use_rcapsule_github_action <- function(path = ".",
                                       entrypoint = NULL,
                                       overwrite = FALSE) {
  root <- normalize_project_path(path, must_exist = TRUE)
  real_root <- canonical_real_dir(root)

  ep_val <- ""
  if (!is.null(entrypoint)) {
    ep_val <- validate_safe_rel_spec_path(as.character(entrypoint), arg = "entrypoint")
  }

  rel_wf <- ".github/workflows/rcapsule-verify.yaml"
  target_path <- assert_confined_path(rel_wf, root = real_root, must_exist = FALSE, arg = "workflow path")
  if (fs::file_exists(target_path) && !isTRUE(overwrite)) {
    cli::cli_abort(
      "Workflow {.path {rel_wf}} already exists. Set {.code overwrite = TRUE} to replace it."
    )
  }

  pkg_ver <- as.character(utils::packageVersion("rcapsule"))
  yaml_lines <- c(
    paste0("# Generated by rcapsule ", pkg_ver),
    "name: rcapsule-verify",
    "",
    "on:",
    "  push:",
    "    branches: [main, master]",
    "  pull_request:",
    "    branches: [main, master]",
    "  workflow_dispatch:",
    "",
    "permissions:",
    "  contents: read",
    "",
    "jobs:",
    "  verify-capsule:",
    "    name: Verify Reproducibility Capsule",
    "    runs-on: ubuntu-latest",
    "    env:",
    paste0("      RCAPSULE_ENTRYPOINT: ", trimws(yaml::as.yaml(ep_val))),
    "    steps:",
    "      - name: Checkout repository",
    "        uses: actions/checkout@v4",
    "        with:",
    "          persist-credentials: false",
    "",
    "      - name: Setup R",
    "        uses: r-lib/actions/setup-r@v2",
    "        with:",
    "          use-public-rspm: true",
    "",
    "      - name: Install rcapsule and project dependencies",
    "        uses: r-lib/actions/setup-r-dependencies@v2",
    "        with:",
    "          extra-packages: any::rcapsule",
    "",
    "      - name: Verify capsule, render certificate, and validate CycloneDX SBOM",
    "        shell: Rscript {0}",
    "        run: |",
    "          library(rcapsule)",
    "          ep <- Sys.getenv('RCAPSULE_ENTRYPOINT', '')",
    "          ep_arg <- if (nzchar(ep)) ep else NULL",
    "          mf <- if (file.exists('capsule.json')) {",
    "            read_capsule_manifest('capsule.json')",
    "          } else {",
    "            create_capsule_manifest('.', entrypoint = ep_arg, output = 'capsule.json')",
    "          }",
    "          ver <- verify_capsule(mf, path = '.', runner = 'sandbox', entrypoint = ep_arg)",
    "          print(ver)",
    "          render_certificate(ver, output = 'capsule_certificate', format = 'both')",
    "          sbom <- export_sbom('.', manifest = mf, output = 'sbom.cdx.json')",
    "          val <- validate_sbom(sbom)",
    "          print(val)",
    "          if (!isTRUE(ver$passed)) stop('Capsule reproducibility verification failed.')",
    "          if (!isTRUE(val$valid)) stop('CycloneDX 1.5 SBOM validation failed.')",
    "",
    "      - name: Upload verification certificate and CycloneDX SBOM",
    "        if: always()",
    "        uses: actions/upload-artifact@v4",
    "        with:",
    "          name: rcapsule-verification-artifacts",
    "          path: |",
    "            capsule_certificate.html",
    "            capsule_certificate.md",
    "            sbom.cdx.json",
    "          if-no-files-found: warn"
  )

  content <- paste0(paste(yaml_lines, collapse = "\n"), "\n")
  # Verify YAML round-trips safely with eval.expr = FALSE
  parsed <- safe_yaml_load(content)
  if (!is.list(parsed) || is.null(parsed$jobs)) {
    cli::cli_abort("Internal error: generated GitHub Actions workflow failed YAML validation.")
  }

  fs::dir_create(fs::path_dir(target_path))
  writeLines(yaml_lines, target_path, useBytes = TRUE)

  structure(
    list(
      path = as.character(fs::path_norm(target_path)),
      content = content,
      lines = yaml_lines,
      entrypoint = if (nzchar(ep_val)) ep_val else NULL
    ),
    class = "rcapsule_github_action"
  )
}

#' @export
as.character.rcapsule_github_action <- function(x, ...) {
  x$content
}

#' @export
print.rcapsule_github_action <- function(x, ...) {
  ep_lbl <- x$entrypoint %||% "<from capsule.json / auto-detected>"
  cli::cli_h1("rcapsule GitHub Actions Verification Workflow")
  cli::cli_ul(c(
    "Workflow file: {.path {x$path}}",
    "Entrypoint: {.val {ep_lbl}}",
    "Lines: {.val {length(x$lines)}}"
  ))
  invisible(x)
}
