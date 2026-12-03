# The written pages: design

Unit 5 of the website (kraison/vivace-graph-site#3, under tracker
kraison/vivace-graph#523). The site's design is
`docs/superpowers/specs/2026-12-03-website-design.md` in
kraison/vivace-graph. This document takes over its sections
"The Try it guide" and "Concepts", as Kevin re-decided them on
2026-12-03, and adds the home page's remaining work.

## Intent

The build (#1) and the theme (#2) publish every repository's own
docs. What is missing is the part written for the site:
- a way to *try* the engine in minutes;
- the ideas explained for readers who don't know Lisp;
- a home page whose claims are all true.

The audience is the site's: Lisp developers first, then people
working on neuro-symbolic AI, ontologies and agent memory
(website design, "Who it is for"). The positioning decides the order
of everything here. VivaceGraph is first a graph database, a Prolog
engine and an expert system, and second a model's memory and its
symbolic half. Time supports the story; it does not lead
(website design, "Positioning").

## Goals

- **A reader can run all three things the site claims, in about 20
  minutes on Linux or macOS:**
  - the graph and its Prolog queries;
  - a rule that fires forward and explains itself;
  - an agent using the memory over MCP.
- **Every command on the Try it pages is checked.** It runs on a fresh
  Linux machine whenever the site or its pins change, so the pages
  never drift from what works.
- **Seven Concepts pages** explain the engine without Lisp, in the
  positioning's order. Kevin reviews them.
- **Every claim on the home page** says what the engine does, in
  words a check of the code supports.

## Non-goals

- **No new library features.** The guide uses what the engine and
  cl-llm do today. A model proposing a rule through MCP (option B of
  the decision below) is later work for cl-llm.
- **No News article in this unit.** The News section exists; articles
  come when there is something to say.
- **No macOS check.** The macOS install commands are shown but not
  run by the check. The spec asks for Linux.
- **No research that is not in the public engine** (website design,
  "Positioning").

## Anti-goals

- **A guide that works only on the author's machine.** Any step that
  needs something not installed by an earlier step is a defect.
- **Concepts pages that read as marketing.** They explain what the
  engine does and stop there. No comparisons with other products;
  those stay in private research.
- **A home page or Concepts page that promises what the engine does
  not do.** Each claim must point to code or a doc that bears it out.

## Constraints

- **The repository is public.** No host names, and no private project
  names, in pages, scripts, workflow or commits.
- **The pages are Markdown,** written for the site under `content/`,
  with the theme's layouts (#2). The nav and the home page's ways in
  pick up `content/try/` and `content/concepts/` when they exist.
- **Concepts pages contain no Lisp.** Prolog-like rule text appears
  only where it is the point, as on the home page's loop.
- **Lisp scripts** follow the house style: spaces only, 80 columns.
- **Pins:**
  - the guide pins a commit of each library it clones;
  - cl-llm has no tags yet, and the engine's next release waits on
    `experiment`;
  - the pins move to tags when they exist;
  - the acceptance is a green check against `experiment`.

## Approaches

### What the guide shows (Kevin, 2026-12-03)

- **A. As the spec had it:** one MCP conversation about memory
  (revising a belief, recording an absence, a guarded query). It
  works today, but it shows the side the positioning puts second,
  and none of the home page's loop.
- **B. The home page's loop through MCP.** This needs new cl-llm tools
  to propose a rule and to ask why, and the unit roughly doubles.
- **C. Two parts:** the loop at a Lisp prompt, then the MCP
  conversation. No new library work, and each audience gets its way in.

**Kevin chose C, and added a third part** that shows the graph
itself: the database and Prolog querying, so the graph is not
undersold. Three parts, in the positioning's order.

### Concepts (Kevin, 2026-12-03)

The spec's list (claims, revision, absence, rules, ontology, vectors,
time travel) predates the positioning. **Kevin accepted** the same
ground reordered: a page for the graph itself first, then rules,
explanations and the ontology. The three time pages become one, and
vectors join the page on working with a model.

### Where the guide's check runs (Kevin, 2026-12-03)

- **A. GitHub's hosted Linux runner:** a workflow in this repository.
  It costs nothing for a public repository, every run is a fresh
  machine, and there is nothing to install or register.
- **B. The self-hosted Linux runner:** a runner registered for this
  repository, with Docker on its host. An infra change first.
- **C. By hand, before a pin moves:** nothing to set up, but it is a
  manual runbook step.

**Kevin chose A.**

## The design

### Home

Mockup E's words stay (`data/home.toml`). Each claim is checked
against the engine, and fixed where it overstates.

The known gap is step 2 of the loop. Its four checks overstate what
the engine does; `docs/rules.md` and `rules/compile.lisp` in
vivace-graph bear out these instead:

| Mockup E says | True of the engine | So step 2 says |
|---|---|---|
| compiles | `compile-rule` screens the text with the query guard; a stored rule that does not compile is refused at commit | compiles under the query guard |
| reads only located-in and flooded | the compiler reports the relations a rule reads (`compiled-rule-reads`) but compares them with nothing | reads located-in and flooded |
| changes nothing outside its conclusion | the body runs with effects off; a run writes its conclusions and their derivations, nothing else | writes only its conclusions |
| stays within its inference budget | a run-time limit, not a check on the text | runs within an inference budget |

The plan cites the lines for each.

**The loop's rule is shorthand** (Claude's call, after the builder
check). The engine stores a forward rule as `claim/7` text with its
family, namespaces and keys, not as `(<- (at-risk ?pump) ...)`. The home
page keeps the readable form, which is what the rule means. Part 2 of
Try it shows the stored text and says the home page writes it short.
Step 5 says only what the engine records:
- the rule's name and version (the `rule` record keeps no proposer);
- the facts the conclusion rests on, with their sources and times.

"Proposed by a model, accepted 9 February" goes.

Nothing else changes on the home page: Try it and Concepts appear in
the nav and the ways in once their pages exist.

### Try it

One running example: a small irrigation network of fields, pumps,
pipes and sensors. Its pump in a flooded field is the home page's.

**Layout (Kevin, 2026-12-03, after the builder check).** The pages use
the docs layout: the sidebar lists the four pages, and previous/next
walks through the parts. Two pieces of mockup E's Try it view are added
to the stylesheet:
- its large numbered steps, for each page's steps;
- its conversation style, for part 3's pasted conversation.

E's single-column Try it view is not built.

```
content/try/
  _index.md      Try it: what you need, and the install      ~5 min
  graph.md       1  The graph                                 ~5 min
  rules.md       2  Rules that act                            ~5 min
  agent.md       3  Agent memory                              ~5 min
```

- **Install** (`_index.md`):
  - SBCL from the package manager (apt; Homebrew on macOS) and
    Quicklisp;
  - five repositories cloned at their pins into
    `~/quicklisp/local-projects/`: vivace-graph (`experiment`),
    cl-temporal-extent, cl-llm, cl-mcp and opsis. Everything else
    they need is in Quicklisp;
  - SBCL started with a 4 GB heap (`--dynamic-space-size 4096`);
  - a system directory set (`graph-db:*system-directory*`), and graphs
    made with a small buffer pool (`:buffer-pool-size 1000`). The
    buffer pool is process-wide and sized by the first graph.

  Each part then stands alone.
- **1, the graph:**
  - fields, pumps and pipes defined as vertex and edge types;
  - about ten nodes created in one transaction;
  - "which pumps are in field-3", once as a traversal and once as a
    Prolog query;
  - a recursive Prolog rule: which fields drain into field-3;
  - a graph algorithm called as a Prolog predicate: shortest path
    along the pipes, `shortest-path/4` from `graph-db/algorithms`,
    weighted by each pipe's length;
  - an index lookup (`def-index`, `index-lookup`).
- **2, rules that act:**
  - claims stating that pump-7 is located in field-3 and that
    sensor-12 reports field-3 flooded, each from a named source;
  - the at-risk rule as text, first checked (`compile-rule`) and then
    stored (`make-rule`). This is the path for text a model proposes;
    `def-rule` is the in-image escape hatch and is not shown;
  - forward rules enabled (`enable-forward-rules`) before the last
    premise is committed;
  - the flooded reading arrives, and the conclusion appears without
    anyone asking, under the producer `rule/at-risk`;
  - asking why (`premises-of`) returns the facts it rests on, with
    their sources and standing, and the rule's name and version.
    The engine has no single "explain" for a derivation; the page
    shows the premises and the derivation records.
- **3, agent memory:**
  - one `claude mcp add` line (and the equivalent for other MCP
    clients) adds cl-llm's memory server. Its variables are passed
    with `env`: `CL_LLM_MEMORY_QUERY_TOOL=1` for the guarded query
    tool, and an explicit `CL_LLM_MEMORY_PRODUCER`, since the default
    takes the host name, which may not be canonical;
  - one SBCL command first builds the server's systems, so the
    client's first launch does not time out compiling them;
  - a short conversation to paste in. The agent records a belief,
    replaces it and still answers what it believed before; it records
    "I looked and found nothing" as a fact of its own; and it answers
    a Prolog query over its memory through the guarded query tool.
    The tools behind it: `conclude` twice on one subject and relation
    (the second closes the first, and both are kept), `recall` with
    `at` for what was believed then, `conclude-absence` with standing
    `searched-empty`, and `query`.
- **The pages show the scripts' own text.**
  - Each part's commands live in a script under `guide/`, with named
    regions.
  - A shortcode puts a region on its page, so the page and the check
    cannot disagree.
  - The pages hold only prose and shortcode calls, never a copied
    command.

A step that writes files writes under one directory the reader names
at the top (`/tmp/vivace-try/` by default): the system directory, the
graphs and the memory's store. Starting again is deleting it.

### The guide's check

- **`scripts/check-guide.sh` runs the guide from nothing** in a fresh
  `debian:stable` container:
  - the install, with the pins;
  - part 1's and part 2's scripts in SBCL, comparing what each step
    prints with what its page says it prints;
  - for part 3, the memory server started by the same command the page
    gives, then sent the tool calls the conversation would make, with
    cl-mcp's own client (`cl-mcp/client`, as cl-llm's
    `tests-agent-mcp/process-tests.lisp` does). A model's words cannot
    be scripted, but the calls the conversation needs can.

  It exits non-zero on any difference.
- **A workflow** runs it on GitHub's hosted Ubuntu runner:
  - on a push to `main` that touches `guide/`, `content/try/` or the
    pins;
  - on demand (`workflow_dispatch`), for a pin about to move;
  - weekly, so drift in Quicklisp or Debian shows before a reader
    finds it.
- **The manifest is the one source of the pins** (Claude's call, after
  the builder check):
  - The guide clones the commits the site's build resolved from
    `site.sexp`, which the build already records in
    `build/data/build.json`. The install page renders its clone
    commands from that data, and the check runs at those commits. The
    published docs and the guide therefore come from the same commits.
  - The check takes the pins as an argument: a `build.json`, or, by
    default, the manifest's refs resolved the way the build resolves
    them.
  - The refs stay branches until the engine release, then tags
    (website design). The check runs before the manifest moves.
  - Going live (#4) runs it against the build being published.

### Concepts

```
content/concepts/
  _index.md      what these pages are, and the order to read them
  graph.md       1  The graph and its questions
  rules.md       2  Rules that run both ways
  explain.md     3  Every conclusion explained
  ontology.md    4  An ontology kept at commit
  claims.md      5  What a fact carries
  time.md        6  What it knew, and when
  models.md      7  Working with a model
```

1. **The graph and its questions:** vertices and edges, typed; asking
   questions in Prolog over them; recursion and tabling; graph
   algorithms used as predicates.
2. **Rules that run both ways:** backward, to answer a question;
   forward, from each commit, to keep conclusions current;
   productions that act on what is derived.
3. **Every conclusion explained:** a derived fact keeps its
   derivation (the rule, the facts it rests on, who stated them);
   asking why.
4. **An ontology kept at commit:** value, cardinality, domain, range
   and disjointness constraints, checked inside the transaction.
5. **What a fact carries:** a claim's subject, relation, object,
   source and standing (observed, inferred, asserted), and its two
   time axes.
6. **What it knew, and when:** revision without loss; the kinds of
   absence; time known only roughly; reading the graph as of an
   earlier moment.
7. **Working with a model:**
   - the engine as an agent's memory;
   - logic a model writes, run under the engine's budgets and checks;
   - vector search beside the symbols.

Each page:
- is written without Lisp, and explains with the running example
  where it can;
- has a figure where one helps, drawn as an SVG with the house's
  hand-placed method;
- ends with links to the manual section and the cl-llm document that
  cover it.

Kevin reviews each page before the unit is done.

## Acceptance

- Kevin has reviewed the Concepts pages.
- The guide's check passes on the hosted runner against `experiment`.
- The strict build is clean, with Try it and Concepts in the nav.

## Left to the builder

- **The exact forms in each part's script,** within the example and
  the steps above, using the engine's and cl-llm's public API.
- **The shortcode's region syntax.**
- **How the check compares a step's output with its page.**
- **The Concepts pages' figures:** which pages get one, and what each
  draws.
- **Wording,** within the pages' outlines, for Kevin's review.
