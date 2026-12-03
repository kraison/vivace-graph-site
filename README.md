# vivace-graph-site

The website for [vivace-graph](https://github.com/kraison/vivace-graph)
and its libraries, to be served at
`https://www.chatsubolabs.com/vivace-graph/`.

Hugo builds the site from each documented repository's own files,
taken at the ref the manifest, `site.sexp`, names. A small Common Lisp
system, `vgsite`, fetches the sources, places their pages, splits the
engine's manual by chapter, generates an API reference and release
notes, and checks the result. `docs/architecture.md` draws it.

Status: the build (kraison/vivace-graph-site#1) and the theme
(kraison/vivace-graph-site#2) are done; the written pages are
kraison/vivace-graph-site#3. The design is
`docs/superpowers/specs/2026-12-03-website-design.md` in
kraison/vivace-graph, and the plans are in `docs/superpowers/plans/`
here.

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

## Previewing

Two ways, for two jobs:

- **Layout work:** build once, then `hugo server`. The site is at
  `http://localhost:1313/vivace-graph/` and reloads as `layouts/`,
  `assets/` and `data/` change. It shows Hugo's output only, so code is
  not highlighted.
- **The finished site:** `scripts/build.sh`, then `scripts/serve.sh`,
  which serves `public/` as the live host will, at
  `http://localhost:8767/vivace-graph/`.

The wordmark's font, Neuropol, is never committed: this repository is
public, and the live site loads the copy WordPress already serves on
the same origin. Previews use a local copy in the git-ignored
`dev/fonts/`; without it the wordmark falls back to Avenir Next:

    mkdir -p dev/fonts
    curl -fsS -o dev/fonts/NEUROPOL.ttf \
      https://www.chatsubolabs.com/wp-content/uploads/fonts/NEUROPOL.ttf

## The theme

The look is mockup E, chosen 2026-12-03; `mockups/` on the `look-2`
branch holds it and the others.

- `layouts/`: the home page (`index.html`, `partials/home/`) and one
  layout for every other page (`partials/docs/`): sidebar, crumbs,
  source link, previous and next, and the section listings.
- `assets/css/site.css`: the colour tokens, light and dark, and every
  style. Dark follows the system until the reader picks.
- `static/js/site.js`: the theme switch, Copy buttons, the "On this
  page" box, search and the API filter. Every page reads without it.
- `data/home.toml`: the home page's words.
- `src/highlight.lisp`: colours Lisp and Prolog in `public/` after
  Hugo, whose own highlighting is off.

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
