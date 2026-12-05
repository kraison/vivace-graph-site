# CLAUDE.md

Guidance for Claude Code in this repository. The global rules in
`~/.claude/CLAUDE.md` apply; this file adds what is particular here.

## What this is

The website for vivace-graph and its public libraries. The design is
`docs/superpowers/specs/2026-12-03-website-design.md` in
kraison/vivace-graph, and its tracker is kraison/vivace-graph#523. The
build's plan is `docs/superpowers/plans/2026-12-03-site-build.md`.

## Rules

- **This repository is public.** No host name of Kevin's machines and
  no private project's name may appear in any file, commit message or
  issue. The `public-repo-hostnames` hook refuses a push that adds a
  host name. Private names are kept off the site by the build's word
  check, whose list lives outside this repository (`$VGSITE_WORDS`).
- **Fix problems at their source.** A broken link or a private name in
  a published page is fixed in the repository it comes from, never
  filtered here.
- **Every documentation page is built from its repository at a ref.**
  Never copy another repository's text into this one by hand.
- **Run the tests through `scripts/run-tests.sh`**, which puts this
  checkout first on ASDF's registry.
- **Hugo 0.171 or later.** Its security policy must allow `text/org`
  content, which `hugo.toml` sets.
- **Deploy from the build host, never a laptop** (Kevin, 2026-12-05):
  its wrapper and how to run it are in the private infra repository's
  notes for the web server. A laptop deploy stalled on a sick disk.
- **The site's own pages follow `docs/voice.md`** (Kevin's rules,
  2026-12-05): problem first, short active sentences, no buzzwords,
  and a bracketed placeholder instead of an unproven claim.
- **Lisp:** spaces only, never tabs, and 80 columns at most.
- **All tests share one package, `vgsite-tests`,** so a helper `defun`
  or test with a name another file already uses silently replaces the
  first. Grep `tests/` before naming one: two files' `make-temp-dir` once
  broke five fetch tests.
