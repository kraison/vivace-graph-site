# Changelog

Notable changes to the site and its build. Format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- **The deploy keeps the GitHub wiki current** (#9). vivace-graph's
  wiki Home was last written for 4.1.0. Now the build fills
  `wiki/vivace-graph/Home.md` with the release and links to the site,
  checks every link, and `scripts/push-wikis.sh` pushes it to the wiki
  after the copy when it differs. A manifest entry names its template
  with `:wiki`.

### Changed

- **vivace-graph at 5.3.1.** The manifest's ref moves from `v5.2.1` to
  `v5.3.1`, so the docs, the API reference, the release notes and the
  wiki's Home follow the release; 5.3.0 is covered with it.
- **The site's own pages in a plainer voice** (#7): the home page,
  Concepts, Try it and the section intros lead with the problem, in
  short active sentences, by the rules in `docs/voice.md`. The home
  heading is "A graph database that shows its work". Concepts quotes
  three numbers from the engine's own benchmarks at 5.2.0: commit
  throughput, index lookup time, and a forward rule's delay.
- **Built from vivace-graph 5.2.1** (#8), so Try it installs the
  release that no longer loses committed nodes when a process is
  killed during a hash split. The numbers in Concepts stay: the
  engine's 5.2.1 check on the same machine agrees with the ones it
  measured.

### Fixed

- **The theme review's minor findings** (#5):
  - The stored theme's key is `vg-theme`, and only `light` or `dark`
    is accepted.
  - Safari 13's `addListener` fallback.
  - Copy reports a refusal, and a live region reads out its result.
  - `site.js` is fingerprinted.
  - The highlighter keeps unknown entities and `|...|` and `\`
    escapes whole, and counts a block only when it changes.
  - API packages are grouped by library under lower-case titles.
  - A library's folders read in manifest order.
  - The manual's front page links on to Chapter 1.
  - The home page's what-it-does block has a heading.
  - Org chapters run h1, h2, h3.
  - Narrow screens get a collapsed "On this page" list.
  - Builds are always Hugo's production environment.
  - The search index's segment rule is tested, and the index leaves
    out empty text.

### Added

- **One command to publish** (#4): `scripts/deploy.sh` refuses a dirty
  tree, builds strictly, refuses a repository whose ref is not a tag,
  runs the guide's check on the build's commits, and copies `public/`
  with rsync to `$VGSITE_DEPLOY`, which is kept outside the
  repository. `--dry-run` lists the copy instead.
- **The local file URL check** (#4): a strict build refuses a page or
  the search index that contains `file://`. A build from a
  local-source manifest, made to test unpushed fixes, puts such URLs,
  with a local home folder, in the Try it clone commands; only a build
  from the manifest's own URLs is published.

### Changed

- **Every repository is pinned to a release** (#4): the manifest
  builds vivace-graph at `v5.2.0`, cl-llm, vivace-cabinet and opsis at
  `v0.1.0`, cl-temporal-extent at `v0.5.0`, cl-mcp at `v0.3.0` and
  cl-mcp-server at `v0.4.4`, rather than at branches.

- **The dropped-HTML check** (#3): `check-site` reports a page where
  Markdown dropped text it read as an HTML tag, such as `<goal>` in
  prose, which it does silently. It found one in the engine's own
  changelog, fixed there.
- **Concepts, pages 5-7, and figures** (#3): what a fact carries,
  what it knew and when, and working with a model. Two hand-placed
  figures, a claim's parts and a belief revised over time, are inlined
  by a `figure-svg` shortcode, so they take the theme's light and dark
  colours.
- **Concepts, pages 1-4** (#3): the graph and its questions, rules
  that run both ways, every conclusion explained, and an ontology kept
  at commit, written without Lisp, each ending with where to read more.
- **The home page's claims** (#3): step 2 of the loop says what the
  engine checks (compiles under the query guard, reads located-in and
  flooded, writes only its conclusions, runs within an inference
  budget), step 5 only what the engine records, and the intro "keeps
  the reason for every conclusion" rather than "can say why it
  concluded anything". Try it now promises twenty minutes.
- **The guide's workflow** (#3): GitHub's hosted Ubuntu runner runs
  `scripts/check-guide.sh` on a push or pull request that touches the
  guide or the pins, on demand, and weekly.
- **Try it, part 3: agent memory** (#3): cl-llm's memory server added
  to Claude Code, and a conversation in which the agent revises a
  belief without losing it, records that it looked and found nothing,
  and queries its memory in Prolog. `guide/3-agent-check.lisp` starts
  the server with the page's own settings and makes the conversation's
  tool calls.
- **Try it, part 2: rules that act** (#3): the home page's loop at an
  SBCL prompt. A rule's text is checked and stored, forward rules are
  turned on, a fact arrives and the conclusion appears unasked, and
  `premises-of` says why.
- **Try it, part 1: the graph** (#3): a small irrigation network
  defined, stored in one transaction, walked, queried in Prolog, given
  a tabled recursive rule, searched for a shortest path and looked up
  by index. The step runner now shows each step's result, as a notebook
  cell does, with no object addresses.
- **The guide's install and its check** (#3): `content/try/` opens
  with the install (SBCL, Quicklisp, the five repositories at the
  build's commits, the first load). `scripts/check-guide.sh` runs the
  guide from nothing, in a fresh Debian container or here with a
  throwaway home, running each install step's own text from
  `guide/install.sh`.
- **The guide's shortcodes** (#3):
  - `guide` puts a named step of a script under `guide/` on a page;
  - `guide-output` puts the output that step prints;
  - `clones` gives the clone commands at the build's commits.

  A missing step or repository fails the build. Try it pages number
  their steps, and a `chat` shortcode styles a conversation, as in
  mockup E.
- **The guide's pins** (#3): the commits the Try it guide clones are
  the ones the manifest's refs resolve to. `manifest-pins` resolves
  them with `git ls-remote`, `write-pins` and `scripts/pins.sh` print
  them as `NAME URL SHA` lines, and `build.json` now records each
  repository's URL.
- **The guide's step runner** (#3): `guide/run-steps.lisp` runs a
  Try it script one form at a time, printing each step's name and the
  values of its last form in a fixed form, addresses dropped, so the
  check can compare them with the page.

- **The third-party check** (#2): `check-site` reports anything a page
  would load from another site (an image, a script, a stylesheet), so
  no page makes a reader's browser call out.
- **Previewing the finished site** (#2): `scripts/serve.sh` serves
  `public/` at `/vivace-graph/`, with the wordmark's font at its live
  path from the git-ignored `dev/`.
- **API and News pages** (#2): the API index lists each package with
  how many of its exported symbols have a docstring, and a package page
  has a field that filters its entries by name in place of an "On this
  page" box. News lists every release note and article.
- **Search** (#2): the home page also writes `index.json`, each page's
  title, section and first 400 words plus an entry for each of its
  headings, so a manual section or an API symbol deep in a long page is
  found; the header's search field fetches it on first use. Pages whose title has every word come first,
  then pages whose text has them; the arrow keys, Enter and Escape work
  the list. The word check now reads `index.json` as well.
- **Docs pages** (#2): every page but the home page has a sidebar of
  the pages around it (the manual grouped by part, a library's pages by
  folder), crumbs, a link to the source file at the commit it was built
  from, previous and next links in the sidebar's order, and an "On this
  page" box built from its headings. The manual's pages name its
  author. On a phone the article comes first.
- **The home page** (#2): mockup E's intro, the five-step loop between
  a model and the engine, what the engine does, the ways in and the
  libraries. Its words live in `data/home.toml`. A way in appears once
  its page exists, and a library added to `site.sexp` is listed with
  the first sentence of its page unless `home.toml` gives its line.
- **The theme's frame** (#2): every page has mockup E's header (the
  Neuropol wordmark, the nav, the theme switch) and a footer naming the
  commit each repository was built from. A nav entry appears only once
  its page exists. The theme follows the system's light or dark setting
  until the reader picks one, which is remembered. Neuropol loads from
  the copy WordPress serves on the same origin and is never committed;
  previews use a git-ignored copy in `dev/fonts/`.
- **Code highlighting** (#2): after Hugo, `highlight-site` wraps the
  tokens of every Lisp and Prolog block in `hl-*` spans (comments,
  strings, keywords, logic variables, numbers, defining heads), and
  rewrites Org code blocks without Hugo's inline colours, so the theme
  colours all code in light and dark. A second run changes nothing.
  Character literals such as `#\;` stay plain. Every code block on a
  page gets a Copy button, except the home page's illustrations.
- **Fetching sources** (#1): `fetch-source` mirrors each repository
  under `cache-dir`, resolves its ref to a commit SHA, and extracts the
  tree cleanly into the destination directory.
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
- **The API reference generator** (#1): a child SBCL loads each
  repository's systems and writes one Markdown page per package, with
  each symbol's kind, lambda list and escaped docstring.
- **Placing pages and rewriting links** (#1): `place-pages`, `page-url`,
  `make-resolver` and `rewrite-links` expand page and asset globs, add
  Markdown and Org front matter, and rewrite relative links to site or
  GitHub URLs while keeping `#` fragments.
- **Release notes** (#1): `release-notes` turns a repository's
  changelog into a page, without its title and with its relative links
  resolved.
- **The build** (#1): `scripts/build.sh` runs `build`, which fetches
  every repository in `site.sexp`, places pages, release notes and the
  API reference under `build/`, runs Hugo into `public/`, and checks
  the result. It records each repository's SHA in
  `build/build-info.sexp`, and two builds of the same SHAs are
  identical. Placeholder section pages stand in until the written
  pages (#3).

### Fixed

- **Chapter titles** (#2): Org's `~code~` and `=verbatim=` markers no
  longer show in a chapter's title, sidebar entry or search result,
  since Hugo prints `#+TITLE` as plain text. URLs are unchanged.
- **Markdown titles** (#2): a title loses its inline-code backticks, and
  a README whose first heading is underlined with `=` no longer shows it
  twice.
- **Long words on phones** (#2): inline code and long URLs wrap, so no
  page scrolls sideways at 375 px.
- **The chat shortcode** (#3) renders its Markdown itself; called with
  `{{% %}}`, its HTML went back through Markdown and was dropped.
- **Part 3's check** (#6) stops the memory server through cl-mcp's own
  `disconnect` with a minute's grace, instead of an internal accessor
  and an unbounded wait, and first confirms the store is marked open,
  so its clean-close check reads the right path.
- **Part 1's walk** (#6) finds field-3 by walking the fields, not with
  a Prolog query a step before Prolog is introduced.
- **Figures on phones** (#6) keep a 560 px minimum and scroll within
  their box, so their labels stay about 12 px instead of 7.
- **The guide's workflow** (#6) also runs when `src/` or `vgsite.asd`
  changes, since `scripts/pins.sh` loads them.
- **Part 3's add and remove lines** (#6) name their scope, `local`, so
  removing the server does not depend on the client's default.
- **Try it, part 2** writes its rule as Lisp forms rather than strings,
  now that the engine takes them (kraison/vivace-graph#531).
- **Wider code blocks.** The article column goes up to 800 px and code
  no longer reserves room for the Copy button, so 80 columns of code
  fit at 1280 px and wider. Prose keeps a 70-character measure, and
  the "On this page" box hides below 1240 px. Blocks that scroll
  sideways at 1440 px: 324 of 2,291 before, 60 after.
