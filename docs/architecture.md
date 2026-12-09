# vivace-graph-site architecture

Drawn from `main` at `c45ec26`, 2026-12-04, with the wiki steps (#9)
added on 2026-12-09. The figures are SVGs drawn by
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
reports what must be fixed, and in a strict build a file:// URL too;
highlight-site colours the code in public/ before the checks; a wiki
template is filled into build/wiki/ and its links
checked.](architecture/pipeline.svg)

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
  links to kraison repositories that are not public, broken internal
  links and anchors, text Markdown dropped as raw HTML, and anything
  loaded from another origin. A strict build also refuses `file://`,
  which a build from local checkouts puts in the clone commands. The
  build also refuses a site with no
  home page, since Hugo only warns when it finds no layouts.
  It reads `index.json` for the words as well. `build/build-info.sexp`
  records each repository's SHA.
- **Wiki Homes** (`src/wiki.lisp`, #9). A repository whose manifest
  entry names a `:wiki` template, such as `wiki/vivace-graph/Home.md`,
  gets its GitHub wiki's Home written to `build/wiki/<name>/Home.md`,
  with the release, the site's URL and the repository's URL filled in.
  Its links to the site must name a page in `public/`, and its links
  into the repository at the tag a file in `build/src/<name>/`; a
  broken one is a problem like any other.

## The guide's check

![The guide's check: pins.sh resolves the manifest's refs to commits;
check-guide.sh, in a fresh debian:stable container, runs each install
region's own text, clones at those commits, runs parts 1 and 2 step by
step and compares them with their expected output, and drives part 3's
memory server with cl-mcp's client. The pages show the same
regions.](architecture/guide.svg)

The Try it pages show their commands from `guide/`, through the
`guide` and `guide-output` shortcodes, and `scripts/check-guide.sh`
runs those same commands:

- **The pins** (`src/pins.lisp`, `scripts/pins.sh`) are the commits the
  manifest's refs resolve to, or those a build recorded in
  `build/data/build.json`; `guide/repos.txt` names the repositories the
  guide clones.
- **The install** runs each region of `guide/install.sh` as it stands.
- **Parts 1 and 2** run in an SBCL process each, through
  `guide/run-steps.lisp`, which prints each step's last values with
  addresses dropped; the check diffs that with the `.expected` file
  the page shows.
- **Part 3** cannot script a model, so `guide/3-agent-check.lisp`
  starts the memory server with the settings in the page's own add
  line and makes the tool calls the page's conversation asks for.

The workflow `.github/workflows/guide.yml` runs it on GitHub's hosted
Ubuntu runner.

## Publishing

![Publishing: scripts/deploy.sh refuses a dirty tree, builds strictly,
refuses a ref that is not a tag, runs the guide's check on the commits
the build recorded, copies public/ over SSH into the directory the web
server's alias serves beside WordPress, and then pushes each wiki Home
the build wrote to its GitHub wiki.](architecture/publish.svg)

`scripts/deploy.sh` is the one command that publishes, and it stops at
the first step that fails:

- **A clean tree**, so what is published is a commit.
- **A strict build**, the build above with a missing word list and a
  `file://` URL counted as problems.
- **Every ref a tag:** each repository in `build/data/build.json`
  must have its ref under `refs/tags/` (`git ls-remote --tags`).
- **The guide's check** on the commits that build recorded
  (`check-guide.sh --pins build/data/build.json`), so the commits the
  Try it pages show are the ones that ran. `--here` runs it without a
  container.
- **The copy:** rsync sends `public/` to `$VGSITE_DEPLOY`, a
  `HOST:DIR/` kept outside this repository, and holds deletions and
  renames until every file has arrived.
- **The wikis** (#9), after the copy, since a Home links to the site:
  `scripts/push-wikis.sh` clones each wiki that has a Home in
  `build/wiki/` (the repository's URL plus `.wiki.git`), and commits
  and pushes the Home only when it differs. A dry run shows the change
  instead.

On the web server, an `Alias /vivace-graph/` in the HTTPS virtual host
serves that directory as static files; WordPress keeps its own
document root, and the wordmark font comes from it. The figure leaves
out the build's own steps, drawn above.

*Drawn from:* `scripts/deploy.sh`, `scripts/push-wikis.sh`,
`src/checks.lisp` (`check-site`'s `:strict`), `src/build.lisp`, and the
web server's virtual host as applied on 2026-12-04.
