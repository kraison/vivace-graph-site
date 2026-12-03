"""docs/architecture/figures.py -- draws the figures in
docs/architecture.md as standalone SVG files beside this script.

Every box and arrow is placed by hand: the coordinates below are the
layout.  After a change the figure shows, edit its function, then run

    python3 docs/architecture/figures.py

and look at the result before committing it.  Python 3, standard
library only, with the shared helpers in svgfig.py (vendored from the
diagrams skill, by way of kraison/vivace-graph)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True  # no __pycache__ beside the figures
from svgfig import Fig, write_figures  # noqa: E402  (vendored beside us)


# ================================================================ FIG 1
# The build, left to right and top to bottom.  Column 1 x 20..190:
# inputs from outside the build (the manifest, the word lists).
# Column 2 x 240..430: fetching and checking.  Column 3 x 480..700: the
# fetched trees, the three writers of generated content, and public/.
# Column 4 x 760..970: the hand-written site, generated content, Hugo.
# A spine at x 455 carries build/src/ to the three writers.
def fig_pipeline():
    f = Fig("pl", 990, 490,
            "The build: the manifest names the repositories; fetch-source "
            "mirrors each and extracts it at a SHA into build/src/; "
            "place-pages, release-notes and a child SBCL per repository "
            "write generated content; Hugo builds public/ from it and the "
            "hand-written pages and theme; highlight-site colours its Lisp "
            "and Prolog in place; check-site reports what must be fixed.")
    # inputs
    f.box(20, 30, 170, 58, "site.sexp",
          ["repositories, refs, pages"], kind="note")
    f.box(20, 400, 170, 62, "$VGSITE_WORDS",
          ["word lists kept", "outside this repository"], kind="note")
    # fetch
    f.box(240, 30, 190, 58, "fetch-source",
          ["mirror, then git archive SHA"], kind="live")
    f.cyl(240, 126, 190, 64, "~/.cache/vgsite/", ["one bare mirror each"],
          kind="store")
    f.cyl(480, 26, 220, 66, "build/src/", ["one tree per repository"],
          kind="store")
    f.edge([(190, 59), (240, 59)])
    f.edge([(335, 88), (335, 126)], cls="soft", start=True)
    f.edge([(430, 59), (480, 59)])
    f.label(455, 52, "SHA", anchor="middle")
    # the three writers
    f.box(480, 150, 220, 62, "place-pages",
          ["front matter; links rewritten;", "the manual split by chapter"],
          kind="live")
    f.box(480, 230, 220, 46, "release-notes", ["each CHANGELOG.md"],
          kind="live")
    f.box(480, 294, 220, 62, "API child SBCL",
          ["loads each repo's systems,", "one page per package"],
          kind="virt")
    f.edge([(590, 92), (590, 118), (455, 118), (455, 181), (480, 181)])
    f.edge([(455, 181), (455, 253), (480, 253)])
    f.edge([(455, 253), (455, 325), (480, 325)])
    # generated and hand-written content, Hugo
    f.cyl(760, 196, 210, 78, "build/content/",
          ["build/static/: assets", "generated, never committed"],
          kind="store")
    f.edge([(700, 181), (730, 181), (730, 228), (760, 228)])
    f.edge([(700, 253), (730, 253), (730, 228)], end=False)
    f.edge([(700, 325), (730, 325), (730, 253)], end=False)
    f.box(760, 30, 210, 58, "content/, layouts/",
          ["pages and theme, in this repo"], kind="note")
    f.box(760, 330, 210, 50, "Hugo", ["0.171+, mounts both"],
          kind="live")
    f.edge([(865, 274), (865, 330)])
    f.edge([(970, 59), (982, 59), (982, 355), (970, 355)])
    # output, highlighting and checks
    f.cyl(480, 398, 220, 64, "public/", ["the site, as files"],
          kind="store")
    f.edge([(760, 355), (730, 355), (730, 414), (700, 414)])
    f.box(760, 404, 210, 62, "highlight-site",
          ["spans for Lisp and Prolog,", "rewritten in place"],
          kind="live")
    f.edge([(865, 380), (865, 404)], cls="soft")
    f.edge([(760, 446), (700, 446)])
    f.box(240, 400, 190, 62, "check-site",
          ["words, private repos,", "broken links and anchors"],
          kind="halt")
    f.edge([(480, 430), (430, 430)])
    f.edge([(190, 431), (240, 431)])
    f.label(335, 480, "build.sh exits 0 only when it finds nothing",
            anchor="middle")
    return f.svg()


FIGURES = [("pipeline", fig_pipeline)]

if __name__ == "__main__":
    write_figures(FIGURES, os.path.dirname(os.path.abspath(__file__)))
