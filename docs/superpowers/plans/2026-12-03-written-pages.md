# The written pages: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use
> superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task.
> Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the pages written for the site, which are:
- the Try it guide in three checked parts;
- seven Concepts pages;
- a home page whose claims are true.

**Architecture:**
- **The guide's commands live in `guide/`,** as scripts with named
  regions, and Hugo shortcodes put each region on its page.
- **`scripts/check-guide.sh` runs the guide from nothing.** It does so
  in a fresh `debian:stable` container, or on the current machine with
  an isolated `HOME`, and compares each step's output with the
  expected text the page shows.
- **A GitHub Actions workflow** runs the check on the hosted Ubuntu
  runner.
- **The pins** are the commits the site's build resolves from
  `site.sexp`.

**Tech stack:** Hugo 0.171 (Markdown pages, shortcodes), Common Lisp
(SBCL, FiveAM, `vgsite`), POSIX shell, Docker, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-03-written-pages-design.md`,
approved by Kevin on 2026-12-03, with its decisions recorded on
kraison/vivace-graph-site#3.

## Global constraints

- **Public repository:** no host names and no private project names,
  in pages, scripts, workflow or commits.
- **Pages:**
  - Markdown under `content/`, in the docs layout;
  - Concepts pages contain no Lisp; rule text appears only where it is
    the point;
  - every claim on a Concepts or home page points, in the plan's
    notes or the commit message, to the doc or code that bears it out.
- **Lisp:** spaces only, 80 columns, terse comments.
- **Test names and helpers:** grep `tests/` before naming one, because
  every suite shares one package.
- **The guide's environment:**
  - SBCL with `--dynamic-space-size 4096`;
  - `graph-db:*system-directory*` set, and `:buffer-pool-size 1000`
    on every `make-graph`;
  - everything the guide writes goes under one folder, `/tmp/vivace-try/`
    by default.
- **The clones:** vivace-graph, cl-temporal-extent, cl-llm, cl-mcp and
  opsis, at the commits the build resolves, into
  `~/quicklisp/local-projects/`.
- **The memory server:**
  - `run-memory-mcp.sh`, started through `env` with
    `CL_LLM_MEMORY_QUERY_TOOL=1` and an explicit
    `CL_LLM_MEMORY_PRODUCER=claude-code/try`;
  - its store under the guide's folder;
  - built once by an SBCL command before the client's first launch.
- **The check:**
  - it runs in `debian:stable`;
  - macOS commands are shown but not checked;
  - it exits non-zero on any difference.
- **Branch and commits:** work on `pages-3`, one commit per task, each
  with a CHANGELOG line.

## Review focus

1. **Running a part twice.** Each part starts by deleting and
   recreating its own subfolder, so it runs again cleanly. It never
   meets a `.dirty` marker or an existing graph from an earlier run
   (Tasks 4–6).
2. **Parts run alone.** Each part runs in its own SBCL process after
   only the install, and the check runs them that way (Task 3).
3. **The first load is slow, and the page says so.** The first
   `ql:quickload` compiles the engine; the check's timeouts allow for
   it (Task 3).
4. **The memory client's first launch.** The page's build command runs
   before `claude mcp add`, so the first launch does not compile
   (Task 6).
5. **A page shows commits the check did not run.** The check accepts
   `--pins build/data/build.json`, so going live (#4) can check
   exactly the build it publishes (Task 1, Task 3).

## Execution

- **Tasks 1 and 2 go to local-agent,** each with its task text and its
  test list. They are `vgsite` Lisp with exact tests.
- **Tasks 3 to 11 Claude does in the session:**
  - the guide's scripts are design (what each step shows) and need
    trying against the real engine;
  - the pages are writing for Kevin's review.
- **One whole-branch review** closes the unit.

---

### Task 1: The pins

**Files:**
- modify `src/build.lisp` (`write-build-json`: add `url`);
- create `src/pins.lisp` (after `build` in `vgsite.asd`);
- export the new functions in `src/package.lisp`;
- create `tests/pins-tests.lisp`;
- create `layouts/shortcodes/clones.html`.

**Interfaces:**
- **Produces:**
  - `build/data/build.json` entries `{"name","url","ref","sha"}`;
  - `(vgsite:manifest-pins site) -> list of (name url sha)`;
  - `(vgsite:write-pins pins stream)`;
  - `scripts/pins.sh [build.json]`;
  - the shortcode `{{< clones >}}`.
- **Consumes:** `read-manifest`, `site-repos`, `repo-url`, `repo-ref`.

What each one does:
- `manifest-pins` resolves each repository's ref with
  `git ls-remote URL REF`. A ref that is already a 40-hex SHA passes
  through.
- `write-pins` writes one line per pin, `NAME URL SHA`.
- `scripts/pins.sh` prints the pins as `write-pins` does. With a
  `build.json` argument it reads that file instead of resolving.
- `{{< clones >}}` renders the clone commands from `hugo.Data.build`,
  one block per repository the guide clones:
  ```
  git clone URL ~/quicklisp/local-projects/NAME
  git -C ~/quicklisp/local-projects/NAME checkout SHA
  ```
  The repositories the guide clones are listed once, in
  `guide/repos.txt` (one name per line: vivace-graph,
  cl-temporal-extent, cl-llm, cl-mcp, opsis). The shortcode reads that
  file, and `check-guide.sh` keeps only those pins.

- [ ] **Write the tests:**
  - `build-json-has-urls`: the fixture build's `build.json` holds each
    repository's `file://` URL.
  - `pins-resolve-branch-refs`: on the two fixture repositories,
    `manifest-pins` gives each one's HEAD SHA.
  - `pins-pass-a-sha-through`: a manifest whose ref is a 40-hex SHA
    gives that SHA without calling git. The test uses a URL that does
    not exist.
  - `pins-line-format`: `write-pins` writes `alpha file:///… 0123…`
    and a newline per pin.
  - `clones-shortcode-renders-the-build`: a fixture page holding
    `{{< clones >}}`, with a `guide/repos.txt` naming `alpha`, shows
    alpha's URL and SHA and not beta's.
- [ ] See them fail, implement, see them pass:
  `scripts/run-tests.sh pins-tests`, then `scripts/run-tests.sh
  build-tests`.
- [ ] Commit.

### Task 2: Regions and the step runner

**Files:**
- create `layouts/shortcodes/guide.html` and
  `layouts/shortcodes/guide-output.html`;
- create `guide/run-steps.lisp`;
- extend the `.steps` and `.chat` styles in `assets/css/site.css`;
- extend the build fixture so it copies `guide/`;
- create `tests/guide-tests.lisp`.

**Interfaces — produces:**
- **Regions.** In a guide script, a region starts at a line
  `;;; step: NAME` (or `# step: NAME` in a shell script) and ends
  before the next such line or at the end of the file.
- **`{{< guide "FILE" "NAME" >}}`** renders that region of `guide/FILE`
  as a code block. The region's step line is dropped, and so is any
  trailing blank line.
- **`{{< guide-output "FILE" "NAME" >}}`** renders the same-named region
  of `guide/FILE.expected` as an output block, captioned "SBCL prints".
- **`guide/run-steps.lisp`**, loaded by the check as
  `sbcl --dynamic-space-size 4096 --script guide/run-steps.lisp
  SCRIPT`, loads `~/quicklisp/setup.lisp` itself (`--script` skips
  the init file), then reads SCRIPT one form at a time in `CL-USER`. It prints `;;; step: NAME` at each region, and
  each form's values with `prin1`, one per line. The printer is bound
  to a fixed state: `*print-case*` `:downcase`, `*print-pretty*` nil,
  `*print-right-margin*` 80. The output is then diffable against
  `SCRIPT.expected`.
- **The styles:**
  - `.steps` gives an `ol` mockup E's large teal numbers;
  - `.chat` gives a conversation, with the reader's lines marked in
    `--now`.

- [ ] **Write the tests:**
  - `guide-region-renders`: a fixture page with `{{< guide
    "demo.lisp" "two" >}}` shows region two's forms and neither of the
    other regions.
  - `guide-output-renders`: the matching `.expected` region appears
    under "SBCL prints".
  - `run-steps-prints-values`: running `run-steps.lisp` on a fixture
    script of `(+ 1 2)` and `(values :a "b")` prints `;;; step: one`,
    then `3`, then `:a` and `"b"`.
- [ ] See them fail, implement, see them pass.
- [ ] Commit.

### Task 3: The install, and the check that runs it

**Files:**
- create `guide/install.sh` with regions `sbcl`, `quicklisp`, `clones`
  and `load`;
- create `scripts/check-guide.sh`;
- create `content/try/_index.md`.

**Interfaces — produces:**
`scripts/check-guide.sh [--here] [--pins FILE] [--parts "1 2 3"]`.
- **The default mode** runs everything in
  `docker run --rm debian:stable`, with this repository mounted
  read-only.
- **`--here`** runs on the current machine with
  `HOME=$(mktemp -d)`, for development. It needs SBCL already
  installed, and skips the apt step.
- **The steps:**
  1. `install.sh` up to `quicklisp`;
  2. the pins, from `--pins` or `scripts/pins.sh`;
  3. the clones;
  4. the `load` step;
  5. each part in its own SBCL process.

  It exits non-zero at the first difference, printing the diff.

`install.sh` reads the pins from its standard input. The page shows
its `sbcl` and `quicklisp` regions through `{{< guide >}}`, the clones
through `{{< clones >}}`, and its `load` region. The macOS line
(`brew install sbcl`) is prose beside the apt line.

- [ ] Write `install.sh` and the check, and run
  `scripts/check-guide.sh --here --parts ""` until the install and
  load pass on this machine.
- [ ] Write `content/try/_index.md`:
  - what you need;
  - the install, through the shortcodes;
  - "starting over is deleting `/tmp/vivace-try/`";
  - that the first load compiles for a few minutes;
  - links to the three parts.
- [ ] Commit.

### Task 4: Part 1, the graph

**Files:** create `guide/1-graph.lisp`, `guide/1-graph.lisp.expected`
and `content/try/graph.md`.

The steps follow the spec's part 1, on the irrigation example:
1. Load `graph-db` and `graph-db/algorithms`, and set the folder.
   Delete and recreate `/tmp/vivace-try/graph/`.
2. `def-vertex` field, pump and sensor; `def-edge` pipe (pump to
   field, weighted by length) and located (pump to field).
   `make-graph :farm … :buffer-pool-size 1000`.
3. One `with-transaction`: four fields, three pumps and the pipes and
   locations between them, about ten nodes.
4. "Which pumps are in field-3":
   - as `outgoing-edges` or `map-edges`;
   - as a `select`, printing pump names.
5. A recursive `<-` rule ("which fields drain into field-3") with
   `table-functor`, queried with `select`.
6. `shortest-path/4` between two fields along the pipes, printing the
   names on the path and its cost.
7. `def-index` on pump name, then `index-lookup`.
8. `close-graph`.

Every step prints names, counts or costs, never a node or an id, so
the expected output is stable.

- [ ] Write the script and run it with `run-steps.lisp` until its
  output is right. Save that output as the `.expected` file, reading
  every line.
- [ ] `scripts/check-guide.sh --here --parts 1` passes.
- [ ] Write the page: one `{{< guide >}}` and one `{{< guide-output >}}`
  per step, with a sentence before each saying what it shows.
- [ ] Commit.

### Task 5: Part 2, rules that act

**Files:** create `guide/2-rules.lisp`, `guide/2-rules.lisp.expected`
and `content/try/rules.md`.

The steps:
1. Load `graph-db/rules`, and set the folder (`/tmp/vivace-try/rules/`,
   recreated).
2. `def-claim-classes field-claim :farm2` (non-temporal) and
   `def-rules-schema`, then `make-graph`.
3. Two claims, each with its source and `:observed` standing:
   - pump-7 is located in field-3, from `survey`;
   - field-3 is flooded, from `sensor-12`.

   The second is held back.
4. The rule as text:
   - `compile-rule` on a `make-rule-spec` prints that it compiled and
     the relations it reads (`compiled-rule-reads`);
   - then `make-rule` stores it (name `at-risk`, version `1`);
   - the page says this is the home page's
     `(<- (at-risk ?pump) …)`, written as the engine stores it.
5. `enable-forward-rules`.
6. Commit the flooded claim. `claims-by-producer … "rule/at-risk"` now
   shows pump-7 at risk, with nobody having asked.
7. `premises-of` on that conclusion prints each premise's relation,
   source and standing, and the conclusion's rule and version.
8. `close-graph`.

- [ ] Script, expected output, `scripts/check-guide.sh --here --parts
  2`, and the page, as in Task 4.
- [ ] Commit.

### Task 6: Part 3, agent memory

**Files:**
- create `guide/3-agent.sh` (regions `build`, `add`);
- create `guide/3-agent-check.lisp`;
- create `content/try/agent.md`.

The pieces:
- **`build`:** one SBCL command that quickloads `cl-llm/agent/mcp` and
  `cl-llm/agent/prolog`.
- **`add`:** the `claude mcp add --scope user memory -- env
  CL_LLM_MEMORY_QUERY_TOOL=1 CL_LLM_MEMORY_PRODUCER=claude-code/try
  CL_LLM_MEMORY_STORE=… CL_LLM_MEMORY_SYSTEM=… CL_LLM_MEMORY_CLOCK=…
  …/run-memory-mcp.sh` line. The page gives the generic
  `command` plus `env` form beside it, for other MCP clients.
- **`3-agent-check.lisp`** starts the server with the same environment
  through `cl-mcp/client`. It then makes the conversation's tool
  calls and asserts each result:
  1. `conclude` that pump-7 is located in field-3;
  2. `conclude` that it is located in the depot, so the first belief
     is closed, not deleted;
  3. `recall` shows two records, the old one with `current` false and
     a `superseded-by`;
  4. `recall` with `at` before the move gives field-3;
  5. `conclude-absence` on pump-7's `release-date`, with
     `searched-empty`;
  6. `query` returns pump-7's relations as rows.

  It checks that the store is left with no `.dirty`.
- **The page** shows the `build` and `add` regions, then the
  conversation in `.chat` style. Each of the reader's lines is
  followed by one sentence on what the agent should do and which
  tool shows it.

- [ ] Write it, and run `scripts/check-guide.sh --here --parts 3`.
- [ ] Commit.

### Task 7: The workflow

**Files:** create `.github/workflows/guide.yml`.

- **Triggers:**
  - `push` to `main` with paths `guide/**`, `content/try/**`,
    `site.sexp`, `scripts/check-guide.sh` and `scripts/pins.sh`;
  - `pull_request` with the same paths;
  - `workflow_dispatch`;
  - `schedule` weekly.
- **Runner and job:** `ubuntu-latest`. One job: check out, then
  `scripts/check-guide.sh`.

The first hosted run needs the branch on GitHub. That is a push, and
it waits for Kevin's word.

- [ ] Write the workflow.
- [ ] Lint it with `actionlint` if available, else read it against
  GitHub's syntax.
- [ ] Commit.

### Task 8: The home page

**Files:** modify `data/home.toml`.

- **Step 2's checks:**
  - "compiles under the query guard";
  - "reads located-in and flooded";
  - "writes only its conclusions";
  - "runs within an inference budget".
- **Step 5:**
  - "by rule `at-risk`, version 1" replaces "proposed by a model,
    accepted 9 February";
  - each premise line keeps its source and time.
- **Every other claim** on the home page is read against vivace-graph's
  `docs/rules.md`, `docs/guarded-query.md` and its manual. A claim that
  overstates is reworded.

- [ ] Make the edits. In the commit message, list each claim with the
  doc and section that bears it out.
- [ ] Commit.

### Task 9: Concepts, pages 1–4

**Files:** create `content/concepts/_index.md`, `graph.md`, `rules.md`,
`explain.md` and `ontology.md`.

- **The pages:** each page follows its outline in the spec. Where it
  can, it uses the irrigation example, and it ends with "Read more"
  links to the manual chapter or section and the cl-llm document.
  - **1, the graph:** typed vertices and edges, Prolog over them,
    recursion and tabling, algorithms as predicates (manual chapters
    6, 7 and 14).
  - **2, rules:** backward, forward from commits, productions
    (`docs/rules.md`: "Forward evaluation", productions).
  - **3, explanations:** derivations, premises, sources
    (`docs/rules.md`: "Provenance").
  - **4, the ontology:** the five constraints, checked at commit
    (manual chapter 8, constraint sections).
- **The index** says what the pages are, for whom, and the order to
  read them.

- [ ] Write the pages. For each claim, note its source in the commit
  message.
- [ ] Commit.

### Task 10: Concepts, pages 5–7, and figures

**Files:** create `content/concepts/claims.md`, `time.md` and
`models.md`, and the figures.

- **The pages:**
  - **5, claims:** subject, relation, object, source, standing, two
    time axes (manual chapter 18; cl-llm `docs/agent-memory.md`).
  - **6, time:**
    - revision without loss;
    - the kinds of absence (searched-empty, determined-empty,
      uncovered, indeterminate);
    - time known roughly (cl-temporal-extent);
    - time travel (`docs/time-travel.md`).
  - **7, models:**
    - memory;
    - model-written logic under budgets (`docs/guarded-query.md`);
    - vectors beside symbols (cl-llm `docs/agent-memory.md`).
- **Figures:** where a figure helps, at least for page 5 (a claim's
  parts) and page 6 (revision and absence on one line). They are drawn
  in a script beside `docs/architecture/figures.py` with its helpers,
  and inlined by a shortcode so they follow the light and dark theme.

- [ ] Write the pages and draw the figures. Look at each in both
  modes.
- [ ] Commit.

### Task 11: Docs, the strict build, and the hand-off

- [ ] **Update the docs:**
  - the README: the guide, `check-guide.sh` and how to run it;
  - `docs/architecture.md`: the guide's check in a figure and the
    text;
  - the CHANGELOG;
  - the website design in kraison/vivace-graph: a pointer in its
    "The Try it guide" and "Concepts" sections to this spec.
- [ ] Run the strict real build. Then check, in a browser, in both
  modes and at 375 px:
  - the nav;
  - every Try it page;
  - every Concepts page.
- [ ] Hand Kevin the Concepts pages for review (the unit's
  acceptance).
- [ ] Ask for his word to push the branch, so the hosted check can
  run.
- [ ] Commit.
