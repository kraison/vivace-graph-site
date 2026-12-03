# vivace-graph-site

The website for [vivace-graph](https://github.com/kraison/vivace-graph)
and its libraries, to be served at
`https://www.chatsubolabs.com/vivace-graph/`.

Hugo builds the site from each documented repository's own files,
taken at the ref the manifest, `site.sexp`, names. A small Common Lisp
system, `vgsite`, fetches the sources, places their pages, splits the
engine's manual by chapter, generates an API reference and release
notes, and checks the result. `docs/architecture.md` draws it.

Status: under construction (kraison/vivace-graph-site#1). The design is
`docs/superpowers/specs/2026-12-03-website-design.md` in
kraison/vivace-graph, and the plan for the build is
`docs/superpowers/plans/2026-12-03-site-build.md` here.

## Requirements

- SBCL with Quicklisp (`cl-ppcre`, `fiveam`).
- Hugo 0.171 or later.
- git, and network access to GitHub to fetch the repositories.

## Building

    scripts/build.sh            # build into public/ and check it
    scripts/build.sh --strict   # a missing word list is a problem too

The build exits 0 only when its checks find nothing. A problem in a
published page, such as a broken link or a private name, is fixed in
the repository the page comes from, never here.

`$VGSITE_WORDS` names the word lists the check reads, colon-separated.
They are kept outside this repository: a `.tsv` contributes its first
column, with its third column saying `word` or `segment`; any other
file has one word per line. `$VGSITE_CACHE` moves the cache of fetched
repositories from `~/.cache/vgsite/repos/`.

To preview, build once and run `hugo server`; the site is at
`http://localhost:1313/vivace-graph/`.

## Adding a repository

Add an entry to `site.sexp`'s `:repos`: its `:name`, `:url` and `:ref`,
then `:pages`, each a source path or a glob with a `:section` (and
optionally `:slug`, `:title`, `:weight` and `:split :chapters`), plus
`:assets` for images, `:changelog` for release notes, and `:api` with
the `:systems` to load and the `:packages` to document. If its pages
link to it on GitHub, add its name to `:public-repos`.

## Tests

    scripts/run-tests.sh            # the whole suite
    scripts/run-tests.sh NAME       # one test or sub-suite

The build tests need Hugo; the API reference tests start a child SBCL.

## Licence

This repository's own code and pages are MIT (`LICENSE`). The
documentation it publishes keeps the licence of the repository it comes
from.
