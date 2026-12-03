# The site's build: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task.
> Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a command that fetches each repository at a given ref, turns
its docs into Hugo content, generates an API reference, runs Hugo, and
checks the result, so that building the same refs twice gives the
same site.

**Architecture:** a small Common Lisp system, `vgsite`, drives the
build. Fetched sources and generated content go under `build/`, which
Hugo mounts beside the hand-written `content/`. The API reference is
written by a child SBCL per repository, with that repository's systems
loaded. The checks read Hugo's output in `public/`.

**Tech stack:** SBCL, ASDF and Quicklisp (`cl-ppcre`, `fiveam`;
`sb-introspect` in the child), Hugo 0.171 or later, git.

**Spec:** kraison/vivace-graph
`docs/superpowers/specs/2026-12-03-website-design.md`, sections "The
site's repository", "The build", "The API reference" and "Checks".
Tracker kraison/vivace-graph#523; this unit is kraison/vivace-graph-site#1.

## Global constraints

- **Public repository.** No host name of the author's machines, and no
  private project's name, in any file, commit message or issue. A
  Claude Code hook refuses pushes that add one.
- **Lisp:** spaces only, never tabs, and 80 columns at most. Each
  docstring says what the function does, what it returns, and the one
  trap a caller must know.
- **Branches:** the work goes on branch `site-build-1`, one commit per
  task. Commit messages end with the project's Co-Authored-By line.
- **Docs travel with code:** every task that changes `src/` or
  `scripts/` adds a line under `## [Unreleased]` in `CHANGELOG.md`, and
  the README says how to build.
- **Running the tests:** `scripts/run-tests.sh` runs them. It puts this
  checkout first on ASDF's source registry, runs the FiveAM suite
  `vgsite-tests`, and exits non-zero on any failure.
- **Hugo** needs `[security] allowContent = ['text/markdown',
  'text/html', 'text/org']`, or it refuses `.org` content.
- **Org output:** Hugo renders Org headings with positional ids
  (`headline-23`). The build gives every heading a `CUSTOM_ID`, so
  links survive edits.
- **Paths:**
  - `build/` and `public/` are generated and gitignored.
  - The cache of fetched repositories is `~/.cache/vgsite/repos/`, or
    `$VGSITE_CACHE` if set.
- **The word list** is never in this repository. `$VGSITE_WORDS` is a
  colon-separated list of files:
  - a `.tsv` file contributes its first column, with `word` or
    `segment` taken from its third column, as in infra's
    `host-aliases.tsv`;
  - any other file contributes one word per line, ignoring blanks and
    `#` comments.
- **Untested here:** the public site's look (unit 4) and its
  hand-written pages (unit 5). This unit ships placeholder layouts and
  a placeholder home page.

## Review focus

1. A link whose target has a `#fragment`, or a percent-encoded or
   spaced path, keeps its fragment and resolves (Task 3).
2. An Org file with no `** ` chapter headings becomes one page, not
   zero (Task 4).
3. A docstring holding Markdown or HTML metacharacters (`*`, `_`, `<`,
   `&`, a leading `#`) renders as literal text (Task 6).
4. A ref that is a branch resolves to a SHA, and the build records it,
   so the same SHAs give the same site (Tasks 2 and 8).
5. The word check catches a name inside a URL, an attribute or a
   different case, and the private-repo check catches a GitHub link to
   an unlisted kraison repository (Task 7).

---

### Task 1: The skeleton and the manifest

**Files:**
- Create: `README.md`, `CLAUDE.md`, `LICENSE`, `CHANGELOG.md`,
  `.gitignore`, `vgsite.asd`, `src/package.lisp`, `src/manifest.lisp`,
  `scripts/run-tests.sh`, `tests/package.lisp`, `tests/manifest-tests.lisp`
- Test: `tests/manifest-tests.lisp`

**Interfaces:**
- Produces, in package `vgsite`:
  - structs `site` (`base-url`, `public-repos`, `repos`), `repo`
    (`name`, `url`, `ref`, `pages`, `assets`, `changelog`, `api`) and
    `page-spec` (`source`, `section`, `slug`, `title`, `weight`, `split`).
  - `(read-manifest pathname) -> site`. It reads one plist form from
    the file:
    ```lisp
    (:base-url "https://www.chatsubolabs.com/vivace-graph/"
     :public-repos ("vivace-graph" "cl-llm" ...)
     :repos ((:name "cl-llm" :url "https://github.com/kraison/cl-llm"
              :ref "main"
              :pages (("README.md" :section "libraries/cl-llm"
                                   :slug "_index" :title "cl-llm")
                      ("docs/*.md" :section "libraries/cl-llm"))
              :assets ("docs/architecture/*.svg")
              :changelog "CHANGELOG.md"
              :api (:systems ("cl-llm") :packages ("CL-LLM")))))
    ```
    A `:source` may be a glob (`*` within one path segment), and it
    expands at placement time. `:slug` defaults to the file's name
    without its type; `:title` defaults to the file's first heading.
    It reads with `*read-eval*` bound to nil.
  - Condition `manifest-error`, signalled for a missing `:name`,
    `:url` or `:ref`, a duplicate repo name, or an unknown key.
- `LICENSE` is MIT for this repository's own code and pages (Claude's
  call). The README says that published docs keep their own
  repositories' licences.
- `CLAUDE.md` holds this plan's global constraints that bind every
  future session. It points to kraison/vivace-graph's design for the
  rest.

- [ ] **Step 1:** Write `tests/manifest-tests.lisp`:
  - `reads-a-minimal-manifest`: a temp file with one repo; check
    `site-base-url`, `repo-name`, `repo-ref` and one `page-spec-section`.
  - `defaults-slug-from-file-name`: for `"docs/agent-memory.md"`,
    `page-spec-slug` is `"agent-memory"`.
  - `refuses-a-repo-without-a-ref`: `signals manifest-error`.
  - `refuses-a-duplicate-repo-name`.
  - `refuses-read-eval`: a file containing `#.(error "x")` signals an
    error, and that error is not `x`.
- [ ] **Step 2:** Run `scripts/run-tests.sh`. Expected: the tests fail
  on the undefined `read-manifest`.
- [ ] **Step 3:** Write `src/manifest.lisp` to the interface.
- [ ] **Step 4:** Run `scripts/run-tests.sh`. Expected: all pass.
- [ ] **Step 5:** Commit, with message "Skeleton and the manifest reader
  (#1)".

### Task 2: Fetching a repository at a ref

**Files:** Create `src/fetch.lisp`; test `tests/fetch-tests.lisp`.

**Interfaces:**
- `(fetch-source repo dest-dir &key (cache (cache-dir))) -> sha`. It
  clones `repo-url` as a mirror into `cache/<name>.git`, or fetches if
  the mirror exists. It resolves `repo-ref` with `git rev-parse
  REF^{commit}`, then empties DEST-DIR and fills it with
  `git archive SHA | tar -x -C DEST-DIR`. It returns the 40-character
  SHA. An unknown ref signals `fetch-error` naming the ref.
- `(cache-dir) -> pathname`: `$VGSITE_CACHE` or `~/.cache/vgsite/repos/`.

- [ ] **Step 1:** Write the tests. Each makes a temp git repository
  with two commits and a tag, and fetches it by `file://` URL.
  - `fetches-a-branch`: the files of the branch tip appear, and the SHA
    matches `git rev-parse`.
  - `fetches-a-tag`: the files are those of the tagged commit.
  - `refetch-sees-new-commits`: commit again, fetch again; the new
    file appears.
  - `unknown-ref-signals`: `signals fetch-error`.
  - `dest-is-emptied`: a stale file in DEST-DIR is gone after the fetch.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Implement with `uiop:run-program`.
- [ ] **Step 4:** Run them and see them pass.
- [ ] **Step 5:** Commit, with message "Fetch a repository at a ref
  (#1)".

### Task 3: Placing pages and rewriting links

**Files:** Create `src/content.lisp`; test `tests/content-tests.lisp`.

**Interfaces:**
- `(page-url site page-spec) -> string`: `base-url` + section + `/` +
  slug + `/`, and for slug `_index`, the section's own URL.
- `(rewrite-links text format resolver) -> text`.
  - FORMAT is `:markdown` or `:org`.
  - It rewrites Markdown `[t](p)` and `![a](p)`, and Org `[[file:p][d]]`,
    `[[file:p]]` and `[[p][d]]` when P is a relative file path.
  - It calls `(funcall resolver path)` with P without its fragment and
    re-attaches the fragment to the result.
  - Absolute URLs, `mailto:` and fragment-only links are untouched.
- `(make-resolver site repo sha source-file published) -> function`.
  It resolves P relative to SOURCE-FILE's directory within the repo.
  `published` is a hash table from `"repo:path"` to a site URL, with
  pages and assets both in it. A path that is not published becomes
  `https://github.com/kraison/<repo>/blob/<sha>/<path>`.
- `(place-pages site repo sha src-dir content-dir static-dir) -> list of written files`.
  - It expands globs and writes each page under
    `content-dir/<section>/<slug>.<md|org>`.
  - The front matter is YAML for Markdown (`title`, `weight` when set,
    `source: <repo>/<path>@<sha>`). For Org it is `#+TITLE:`,
    `#+WEIGHT:` and `#+SOURCE:` lines replacing any existing
    `#+TITLE:`.
  - It copies `:assets` to `static-dir/src/<repo>/<path>`. Both kinds
    of target go into `published` before any link is rewritten, so a
    link may point forward.

- [ ] **Step 1:** Write the tests. Each runs `rewrite-links` with a
  table resolver, unless it says otherwise.
  - `markdown-link-to-a-published-page`: `[r](rules.md)` becomes the
    page's URL.
  - `fragment-is-kept`: `[r](rules.md#forward-rules)` becomes the
    URL plus `#forward-rules`.
  - `unpublished-file-goes-to-github`: `[s](../tests/x.lisp)` from
    `docs/a.md` becomes `.../blob/<sha>/tests/x.lisp`.
  - `image-to-an-asset`: `![f](architecture/system.svg)` becomes
    `<base>src/vivace-graph/docs/architecture/system.svg`.
  - `absolute-and-anchor-links-untouched`.
  - `org-file-link`: `[[file:perf-baselines.md][baselines]]` from
    `docs/` resolves to the GitHub URL.
  - `percent-encoded-path`: `[x](my%20file.md)` resolves as
    `my file.md`.
  - `place-pages-writes-front-matter`: in a temp tree, one `.md` and
    one `.org`; check the first lines of each written file.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Implement with `cl-ppcre`.
- [ ] **Step 4:** Run them and see them pass.
- [ ] **Step 5:** Commit, with message "Place pages and rewrite their
  links (#1)".

### Task 4: Splitting the manual by chapter

**Files:** Create `src/org-split.lisp`; test `tests/org-split-tests.lisp`.

**Interfaces:**
- `(add-heading-ids text) -> text`. Under every heading line (`*+ `)
  that has no property drawer, it inserts a drawer:
  ```
  :PROPERTIES:
  :CUSTOM_ID: <slug>
  :END:
  ```
  The slug is the heading text, lowercased, with Org markup (`~`, `=`,
  `*`, `/`) and anything outside `[a-z0-9]` replaced by `-`, runs
  collapsed and the ends trimmed. A repeated slug gets `-2`, `-3`.
- `(split-org text) -> list of (title slug weight body)`.
  - The text before the first `** ` heading becomes slug `_index`,
    holding the `#+` keywords and the preface.
  - Each `** ` heading starts a chapter: its title is the heading text,
    its weight its position, and its body its subtree with every
    heading promoted one level. A `* ` part heading is not a page; it
    goes into the following chapter's front matter as `#+PART:`.
  - With no `** ` heading, the whole text is one `_index` entry.
- `place-pages` (Task 3) calls `split-org` for a page-spec with
  `:split :chapters` and writes one page per entry. It calls
  `add-heading-ids` on every Org page.

- [ ] **Step 1:** Write the tests:
  - `ids-are-slugs`: `** Chapter 9: The REST API (~rest.lisp~)`
    gives `chapter-9-the-rest-api-rest-lisp`.
  - `ids-are-unique`: two `*** Example` headings give `example` and
    `example-2`.
  - `existing-drawer-kept`: a heading that already has a
    `:CUSTOM_ID:` keeps it.
  - `splits-chapters`: a three-chapter fixture with a preface gives 4
    entries, in order, with weights 1 to 3 after the preface.
  - `part-heading-becomes-front-matter`.
  - `no-chapters-is-one-page`.
  - `subtree-promoted`: a `*** ` in a chapter becomes `** ` in its page.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them and see them pass.
- [ ] **Step 5:** Commit, with message "Split the manual by chapter,
  with stable heading ids (#1)".

### Task 5: Release notes

**Files:** Create `src/changelog.lisp`; test `tests/changelog-tests.lisp`.

**Interfaces:**
- `(release-notes text repo-name sha resolver) -> text`: Markdown with
  front matter (`title: "<repo> release notes"`, `source:`). The body
  is the changelog without its first `# ` heading, and its links go
  through `rewrite-links` with RESOLVER (from `make-resolver`, Task 3).
- `build` (Task 8) writes it to `content-dir/news/releases/<repo>.md`.

- [ ] **Step 1:** Write the tests:
  - `drops-the-title`.
  - `keeps-sections-in-order`: `## [Unreleased]` stays before
    `## [5.1.0]`.
  - `relative-link-goes-to-github`.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them and see them pass.
- [ ] **Step 5:** Commit, with message "Release notes from each
  changelog (#1)".

### Task 6: The API reference

**Files:**
- Create: `src/apiref.lisp` (the parent side) and `scripts/apiref.lisp`
  (the child)
- Create: `tests/fixtures/apiref-sample/apiref-sample.asd` and
  `package.lisp`
- Test: `tests/apiref-tests.lisp`

**Interfaces:**
- The child script defines package `vgsite-apiref` with
  `(main registry-root out-dir systems packages)`.
  - It initialises ASDF's source registry with `(:tree REGISTRY-ROOT)`
    first, then quickloads SYSTEMS.
  - For each package in PACKAGES it writes `out-dir/<package, downcased>.md`.
  - Front matter: `title: "<PACKAGE>"`, `weight`.
  - The page opens with a line "N of M exported symbols have a
    docstring.", followed by one entry per external symbol, sorted by
    name.
  - Each entry has a `### ` heading `name`, its kind (macro, generic
    function, function, class, variable), and a `lisp` code block with
    the lambda list: `sb-introspect:function-lambda-list`, or for a
    generic function `sb-mop:generic-function-lambda-list`. A class gets
    its direct superclasses.
  - Then comes the docstring, escaped by `escape-markdown`. An entry
    with no docstring has no text after its code block.
- `(escape-markdown string) -> string`. It backslash-escapes `\`,
  `` ` ``, `*`, `_`, `[`, `]` and a `#` that starts a line. It writes
  `&` as `&amp;`, `<` as `&lt;` and `>` as `&gt;`.
- `(generate-api repo src-root out-dir) -> list of pathnames`. It runs
  `sbcl --dynamic-space-size 4096 --non-interactive --load
  scripts/apiref.lisp --eval "(vgsite-apiref:main ...)"` with
  `uiop:run-program`, and signals `apiref-error` with the child's last
  20 lines of output if the child exits non-zero.

- [ ] **Step 1:** Write the fixture system. Its package exports:
  - a documented function with `&key` arguments;
  - an undocumented function;
  - a documented macro;
  - a generic function;
  - a class with one superclass;
  - a special variable with documentation;
  - a function whose docstring is `"Use *x* and <y> & #z."`.
- [ ] **Step 2:** Write the tests, which run `generate-api` on the
  fixture:
  - `writes-one-page-per-package`.
  - `counts-documented`: the page says "6 of 7".
  - `lambda-lists-shown`: the `&key` argument appears in a code block.
  - `undocumented-has-arglist-only`.
  - `kinds-named`: macro, generic function, class, variable.
  - `docstring-escaped`: the page contains `\*x\*`, `&lt;y&gt;`,
    `&amp;` and `#z`, with the `#` mid-line left alone.
  - `child-failure-signals`: a missing system signals `apiref-error`.
- [ ] **Step 3:** Run them and see them fail.
- [ ] **Step 4:** Implement.
- [ ] **Step 5:** Run them and see them pass.
- [ ] **Step 6:** Commit, with message "The API reference generator
  (#1)".

### Task 7: The checks

**Files:** Create `src/checks.lisp`; test `tests/checks-tests.lisp`,
with fixture trees under `tests/fixtures/public-*`.

**Interfaces:**
- `(load-words pathnames) -> list of (word kind)`, per the word-list
  format in Global constraints.
- `(check-site public-dir site &key words) -> list of strings`, one
  problem per string, as `PAGE: reason`. It checks every `.html` file:
  - **Words:** a `word` entry matches case-insensitively, bounded by
    `(?<![a-z0-9])` and `(?![a-z0-9])`, anywhere in the raw HTML,
    attributes and URLs included. A `segment` entry matches only in
    `href`/`src` paths, as a whole `-`, `_`, `.` or `/` segment.
  - **Private repos:** an `href` to `github.com/kraison/<x>` where X is
    not in `site-public-repos`.
  - **Internal links:** an `href` or `src` that is relative, or starts
    with the base URL's path, must name a file in PUBLIC-DIR (a path,
    or the path plus `index.html`). Its fragment, if any, must be an
    `id="..."` in that file.

- [ ] **Step 1:** Write the tests, each on a two-page fixture tree:
  - `clean-site-has-no-problems`.
  - `word-in-text-found`, `word-in-url-found`, `word-case-insensitive`,
    `word-inside-longer-word-ignored`.
  - `segment-only-in-paths`.
  - `private-repo-link-found`: a link to an unlisted kraison
    repository.
  - `broken-link-found` and `missing-anchor-found`.
  - `load-words-reads-tsv-and-txt`.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them and see them pass.
- [ ] **Step 5:** Commit, with message "Checks: words, private repos,
  internal links (#1)".

### Task 8: The build, the manifest and Hugo

**Files:**
- Create: `src/build.lisp`, `scripts/build.sh`, `hugo.toml`,
  `site.sexp`, `content/_index.md` (a placeholder), and
  `layouts/_default/{baseof,single,list}.html` plus `layouts/index.html`
  (placeholders)
- Test: `tests/build-tests.lisp`

**Interfaces:**
- `(build &key (manifest "site.sexp") (root ".") strict) -> problems list`.
  1. Fetch every repo into `build/src/<name>/`.
  2. Place pages and assets into `build/content/` and `build/static/`.
  3. Write release notes and the API reference into `build/content/api/`.
  4. Write `build/build-info.sexp`, listing each repo's name, ref and
     SHA.
  5. Run `hugo --minify=false --destination public`.
  6. Run `check-site`.

  Without `$VGSITE_WORDS`, the word check is skipped with a warning,
  unless STRICT, which makes that an error.
- `scripts/build.sh [--strict]`:
  - checks `hugo version` is at least 0.171 and stops otherwise;
  - runs SBCL with this checkout first on ASDF's registry;
  - exits 0 only when `build` returns no problems.
- `hugo.toml` holds:
  - `baseURL = "https://www.chatsubolabs.com/vivace-graph/"`;
  - the `allowContent` setting from Global constraints;
  - mounts of `content` and `build/content` into `content`, and of
    `static` and `build/static` into `static`;
  - `[markup.goldmark.renderer] unsafe = false`;
  - no use of `now` or `.Lastmod` in templates.
- `site.sexp`, the starting manifest. Refs are branch names until the
  engine release (`experiment` for vivace-graph, `master` for
  cl-temporal-extent, `main` for the rest).
  - **vivace-graph:**
    - pages: the manual, split by chapter, to `docs/manual`; `README.md`
      to `docs/_index`; `docs/rules.md`, `docs/time-travel.md`,
      `docs/guarded-query.md` and `docs/architecture.md` to `docs`;
    - assets: `docs/architecture/*.svg`;
    - API: systems `graph-db`, `graph-db/spacetime` and `graph-db/rules`;
      packages `GRAPH-DB`, `GRAPH-DB.QUERY`, `GRAPH-DB.SPACETIME` and
      `GRAPH-DB.RULES`.
  - **cl-llm:** `README.md`, plus `docs/agent-memory.md`,
    `docs/agent-tools.md`, `docs/agent-harness.md`,
    `docs/conversations.md` and `docs/evidence-bundle.md`, to
    `libraries/cl-llm`; API on `cl-llm` and `cl-llm/memory`, packages
    `CL-LLM` and `CL-LLM.MEMORY`.
  - **cl-temporal-extent:** `README.md`; API on package `TEMPORAL-EXTENT`.
  - **vivace-cabinet:** `README.md`, `docs/conformance.md`,
    `docs/provenance.md` and `docs/benchmarks/README.md`; API on package
    `VIVACE-CABINET`.
  - **cl-mcp:** `README.md`; API on packages `CL-MCP` and `CL-MCP.CLIENT`.
  - **cl-mcp-server:** `README.md`, plus `docs/quickstart.md` and
    `docs/{tutorials,how-to,reference,explanation}/*.md`; no API.
  - **public-repos:** these six, plus `opsis`, `telos` and
    `vivace-graph-site`.

- [ ] **Step 1:** Write `tests/build-tests.lisp`, a test system that
  needs Hugo, on a fixture manifest of two `file://` repositories:
  - `build-produces-pages`: `public/` holds each placed page and the
    API page.
  - `build-records-shas`: `build-info.sexp` names both SHAs.
  - `build-is-deterministic`: two builds give byte-identical `public/`
    trees.
  - `build-fails-on-a-problem`: a fixture page with a broken link
    makes `build` return that problem.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Implement `build`, `scripts/build.sh`, `hugo.toml`
  and the placeholders.
- [ ] **Step 4:** Run them and see them pass.
- [ ] **Step 5:** Run the real build: `scripts/build.sh`, with
  `VGSITE_WORDS` pointing at the private word list. Expected: exit 0,
  and `public/` opens in `hugo server`. A problem from the real repos is
  fixed at its source repository (a broken link, a private name), never
  filtered here; list each one in the hand-off.
- [ ] **Step 6:** Commit, with message "The build, the starting
  manifest and placeholder layouts (#1)".

### Task 9: Architecture figure and README

**Files:** Create `docs/architecture.md` and
`docs/architecture/pipeline.svg`; modify `README.md`.

- [ ] **Step 1:** Draw the pipeline as one hand-placed SVG: the
  manifest, fetch, place and rewrite, split, release notes, API child
  image, Hugo, checks and `public/`. Use the approach of
  kraison/vivace-graph's `docs/architecture/` (`figures.py` and
  `svgfig.py`), with readable labels in both light and dark viewers.
- [ ] **Step 2:** `docs/architecture.md`: the figure, and one paragraph
  per stage naming its source file.
- [ ] **Step 3:** README: requirements (SBCL with Quicklisp, Hugo 0.171
  or later, git), `scripts/build.sh`, `hugo server` for previewing,
  `VGSITE_WORDS`, and how to add a repository to `site.sexp`.
- [ ] **Step 4:** Commit, with message "Architecture figure and README
  (#1)".
