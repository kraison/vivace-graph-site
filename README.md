# vivace-graph-site

The website for [vivace-graph](https://github.com/kraison/vivace-graph)
and its libraries, to be served at
`https://www.chatsubolabs.com/vivace-graph/`.

The site is built by Hugo from each documented repository's own files,
taken at a ref the manifest names. A small Common Lisp system, `vgsite`,
fetches the sources, places their pages, generates an API reference and
checks the result.

Status: under construction (kraison/vivace-graph-site#1). The design is
`docs/superpowers/specs/2026-12-03-website-design.md` in
kraison/vivace-graph; the plan for the build is
`docs/superpowers/plans/2026-12-03-site-build.md` here.

## Tests

    scripts/run-tests.sh            # the whole suite
    scripts/run-tests.sh NAME       # one test or sub-suite

They need SBCL with Quicklisp.

## Licence

This repository's own code and pages are MIT (`LICENSE`). The
documentation it publishes keeps the licence of the repository it comes
from.
