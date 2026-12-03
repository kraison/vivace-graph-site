# vivace-graph-site architecture

Drawn from `look-2` at 2026-12-03. The figure is an SVG drawn by
`docs/architecture/figures.py`, with every box placed by hand, using
the shared helpers in `svgfig.py` (vendored from the diagrams skill, by
way of kraison/vivace-graph). When a change alters what the figure
shows, edit its function, run `python3 docs/architecture/figures.py`,
look at the result, and update this page's date and commit.

The site is built by Hugo from other repositories' files, taken at the
refs `site.sexp` names. Nothing from another repository is copied into
this one; `build/` and `public/` are generated and never committed.

## The build

![The build: the manifest names the repositories; fetch-source mirrors
each and extracts it at a SHA into build/src/; place-pages,
release-notes and a child SBCL per repository write generated content;
Hugo builds public/ from it and the hand-written pages; check-site
reports what must be fixed; highlight-site colours the code in public/
before the checks.](architecture/pipeline.svg)

`scripts/build.sh` checks Hugo's version and runs `vgsite:build`
(`src/build.lisp`), which goes through these steps in order:

- **The manifest** (`src/manifest.lisp`). `read-manifest` reads
  `site.sexp`: the base URL, the public repositories links may point
  to, and for each repository its URL, ref, pages, assets, changelog
  and API systems. It never evaluates `#.`.
- **Fetching** (`src/fetch.lisp`). `fetch-source` keeps a bare mirror
  of each repository in `~/.cache/vgsite/` (or `$VGSITE_CACHE`),
  resolves the ref to a SHA, and extracts that tree into
  `build/src/<name>/`. Every repository is fetched before anything is
  written, because an API child needs all of them on its registry.
- **Pages** (`src/content.lisp`, `src/org-split.lisp`). `place-pages`
  writes each page with front matter, copies assets to
  `build/static/src/<repo>/`, and rewrites relative links: a published
  page or asset gets its root-relative site URL, anything else its
  GitHub URL at the SHA. An Org page's headings get stable ids; a page
  marked `:split :chapters` becomes a section with one page per chapter.
- **Release notes** (`src/changelog.lisp`). Each `CHANGELOG.md` becomes
  `news/releases/<repo>`.
- **API reference** (`src/apiref.lisp`, `scripts/apiref.lisp`). A child
  SBCL per repository loads its systems from `build/src/` and writes
  one page per package, listing every exported symbol, documented or
  not.
- **Hugo** mounts the hand-written `content/`, `static/` and `data/`
  beside the generated `build/content/`, `build/static/` and
  `build/data/` (each repository's SHA, for the footer), lays the pages
  out with the theme in `layouts/` and `assets/`, and writes `public/`
  with `index.json`, the search index.
- **Highlighting** (`src/highlight.lisp`). `highlight-site` wraps the
  tokens of every Lisp and Prolog block in `public/` in `hl-*` spans,
  and rewrites Org code blocks without Hugo's inline colours. Hugo's
  own highlighting is off, so the theme colours all code.
- **Checks** (`src/checks.lisp`). `check-site` reads `public/` for words
  from the lists in `$VGSITE_WORDS`, kept outside this repository,
  links to kraison repositories that are not public, and broken
  internal links and anchors. The build also refuses a site with no
  home page, since Hugo only warns when it finds no layouts.
  It reads `index.json` for the words as well. `build/build-info.sexp`
  records each repository's SHA.
