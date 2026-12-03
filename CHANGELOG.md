# Changelog

Notable changes to the site and its build. Format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- **The manifest** (#1): `read-manifest` reads `site.sexp`, which names
  each repository, its ref and the files it publishes. It refuses a
  missing key, an unknown key or a duplicate repository, and never
  evaluates `#.`.
- **Splitting the manual** (#1): `add-heading-ids` gives every Org
  heading a stable `CUSTOM_ID`, and `split-org` turns a manual into one
  page per chapter, folding part headings into front matter.
- **Checks** (#1): `check-site` reads Hugo's output and reports
  forbidden words (from a list kept outside the repository), links to
  private kraison repositories, broken internal links and missing
  anchors. `load-words` reads the list, and skips a TSV's header row.
