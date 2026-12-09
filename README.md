# vivace-graph-site

The website for [vivace-graph](https://github.com/kraison/vivace-graph)
and its libraries, to be served at
`https://www.chatsubolabs.com/vivace-graph/`.

Hugo builds the site from each documented repository's own files,
taken at the ref the manifest, `site.sexp`, names. A small Common Lisp
system, `vgsite`, fetches the sources, places their pages, splits the
engine's manual by chapter, generates an API reference and release
notes, and checks the result. `docs/architecture.md` draws it.

Status: the build (kraison/vivace-graph-site#1), the theme
(kraison/vivace-graph-site#2) and the written pages
(kraison/vivace-graph-site#3: Try it and Concepts) are built; going
live is kraison/vivace-graph-site#4. The design is
`docs/superpowers/specs/2026-12-03-website-design.md` in
kraison/vivace-graph, and the plans are in `docs/superpowers/plans/`
here.

## Requirements

- SBCL with Quicklisp (`cl-ppcre`, `fiveam`).
- Hugo 0.171 or later.
- git, and network access to GitHub to fetch the repositories.

## Building

    scripts/build.sh            # build into public/ and check it
    scripts/build.sh --strict   # a missing word list is a problem too,
                                # and so is a file:// URL in a page

The build exits 0 only when its checks find nothing. Publish only a
strict build. A problem in a published page, such as a broken link or
a private name, is fixed in the repository the page comes from, never
here.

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

The look is mockup E, chosen 2026-12-03; `mockups/` holds it and the
others.

- `layouts/`: the home page (`index.html`, `partials/home/`) and one
  layout for every other page (`partials/docs/`): sidebar, crumbs,
  source link, previous and next, and the section listings.
- `assets/css/site.css`: the colour tokens, light and dark, and every
  style. Dark follows the system until the reader picks.
- `assets/js/site.js`: the theme switch, Copy buttons, the "On this
  page" box, search and the API filter. Every page reads without it.
  Hugo minifies and fingerprints it, as it does the stylesheet.
- `data/home.toml`: the home page's words.
- `src/highlight.lisp`: colours Lisp and Prolog in `public/` after
  Hugo, whose own highlighting is off.

## The written pages

`content/try/` is the guide and `content/concepts/` the Concepts
pages, in Markdown. Their shortcodes:

- `{{< guide "FILE" "STEP" >}}` shows one step of a script under
  `guide/`, and `{{< guide-output "FILE" "STEP" >}}` what that step
  prints (`guide/FILE.expected`). A step starts at a line
  `;;; step: NAME`, or `# step: NAME` in a shell script.
- `{{< clones >}}` gives the clone commands for the repositories in
  `guide/repos.txt`, at the commits the build resolved.
- `{{< chat >}}` styles a conversation; `{{< figure-svg name="NAME"
  caption="..." >}}` inlines `figures/NAME.svg`, whose `fg-*` classes
  take the theme's colours.

A missing step, repository or figure fails the build.

## The guide's check

    scripts/check-guide.sh                   # in a fresh debian:stable container
    scripts/check-guide.sh --here            # here, in a throwaway HOME
    scripts/check-guide.sh --parts "1 2"     # only some parts
    scripts/check-guide.sh --pins build/data/build.json

It installs everything from nothing, running each install step's own
text from `guide/install.sh`; clones the repositories at their pins
(`scripts/pins.sh`, the manifest's refs resolved, or a build's
`build.json`); runs parts 1 and 2 step by step with
`guide/run-steps.lisp`, comparing what each prints with its
`.expected` file; and drives part 3's memory server with
`guide/3-agent-check.lisp`. The container needs Docker; `--here` needs
SBCL. GitHub's hosted runner runs it (`.github/workflows/guide.yml`) on
a push or pull request that touches the guide or the pins, on demand,
and weekly.

To change a part, edit its script, run it in a home of your own with
`sbcl --dynamic-space-size 4096 --script guide/run-steps.lisp
guide/1-graph.lisp`, read every line it prints, and save that as the
`.expected` file.

## Deploying

    scripts/deploy.sh --dry-run   # everything but the copy and pushes
    scripts/deploy.sh             # publish

One command builds from the manifest and publishes, stopping at the
first failure: the tree must be clean, the build strict, every
repository's ref a tag, and the guide's check must pass on the commits
the build resolved (`--here` runs it without a container). Then
`public/` is copied with rsync to `$VGSITE_DEPLOY`, a `HOST:DIR/` kept
outside this repository, beside the word lists. rsync 3 is needed for
`--delay-updates`; macOS's own `openrsync` lacks it.

Last, `scripts/push-wikis.sh` brings each GitHub wiki the manifest
names up to the release just published (#9). The build fills the
template, such as `wiki/vivace-graph/Home.md`, with the release and the
site's links, and checks those links; the script pushes the result to
the wiki's Home when it differs. So a deploy needs push access to the
wiki, and an edit made on the wiki itself is replaced at the next
deploy: change the template instead.

Deploys run on one build host, not a laptop. Its wrapper sets both
variables, and the private infra repository's notes say which host it is
and how to run it.

## Adding a repository

Add an entry to `site.sexp`'s `:repos`: its `:name`, `:url` and `:ref`,
then `:pages`, each a source path or a glob with a `:section` (and
optionally `:slug`, `:title`, `:weight` and `:split :chapters`), plus
`:assets` for images, `:changelog` for release notes, `:api` with
the `:systems` to load and the `:packages` to document, and `:wiki`
with the path of a template for its GitHub wiki's Home. A template may
use `{{version}}`, `{{tag}}`, `{{site}}` and `{{repo}}`. If its pages
link to it on GitHub, add its name to `:public-repos`.

## Tests

    scripts/run-tests.sh            # the whole suite
    scripts/run-tests.sh NAME       # one test or sub-suite

The build tests need Hugo; the API reference tests start a child SBCL.

## Licence

This repository's own code and pages are MIT (`LICENSE`). The
documentation it publishes keeps the licence of the repository it comes
from.
