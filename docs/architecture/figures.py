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
    f = Fig("pl", 990, 510,
            "The build: the manifest names the repositories; fetch-source "
            "mirrors each and extracts it at a SHA into build/src/; "
            "place-pages, release-notes and a child SBCL per repository "
            "write generated content; Hugo builds public/ from it and the "
            "hand-written pages and theme; highlight-site colours its Lisp "
            "and Prolog in place; check-site reports what must be fixed, "
            "and in a strict build a file:// URL too. A wiki template is "
            "filled into build/wiki/ and its links checked.")
    # inputs
    f.box(20, 30, 170, 58, "site.sexp",
          ["repositories, refs, pages"], kind="note")
    # the wiki Home (#9), in column 2's free rows
    f.box(20, 222, 170, 58, "wiki/NAME/Home.md",
          ["templates, in this repo"], kind="note")
    f.box(240, 212, 190, 78, "wiki Home",
          ["the template filled in;", "its links checked against",
           "public/ and build/src/"], kind="live")
    f.edge([(190, 251), (240, 251)])
    f.cyl(240, 316, 190, 60, "build/wiki/", ["one Home per wiki"],
          kind="store")
    f.edge([(335, 290), (335, 316)])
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
    f.box(240, 400, 190, 78, "check-site",
          ["words, private repos,", "broken links and anchors;",
           "strict: file:// URLs"],
          kind="halt")
    f.edge([(480, 430), (430, 430)])
    f.edge([(190, 431), (240, 431)])
    f.label(335, 498, "build.sh exits 0 only when it finds nothing",
            anchor="middle")
    return f.svg()


# ================================================================ FIG 2
# The guide's check.  Row 1 (y 30): what the check reads -- the manifest,
# the guide's scripts, the pages that show them.  Row 2 (y 150): the
# check's steps inside a fresh container, left to right.  Row 3 (y 290):
# the memory server part 3 drives.  The container is a region x 200..980.
def fig_guide():
    f = Fig("gd", 1000, 380,
            "The guide's check: pins.sh resolves the manifest's refs to "
            "commits; check-guide.sh, in a fresh debian:stable container, "
            "runs each install region's own text, clones at those commits, "
            "runs parts 1 and 2 step by step and compares them with their "
            "expected output, and drives part 3's memory server with "
            "cl-mcp's client.  The pages show the same regions.")
    f.box(20, 30, 160, 58, "site.sexp", ["release tags"], kind="note")
    f.box(20, 150, 160, 62, "pins.sh", ["git ls-remote:", "NAME URL SHA"],
          kind="live")
    f.edge([(100, 88), (100, 150)])
    f.box(400, 30, 260, 58, "guide/",
          ["install.sh, 1-graph, 2-rules, 3-agent", "regions; .expected"],
          kind="note")
    f.box(760, 30, 220, 58, "content/try/",
          ["the guide and guide-output", "shortcodes show regions"],
          kind="note")
    f.edge([(660, 59), (760, 59)], cls="soft")
    f.rect(200, 120, 780, 140, "rg", rx=8)
    f.label(214, 138, "check-guide.sh, in a fresh debian:stable container")
    f.box(220, 150, 170, 62, "install regions",
          ["sbcl, quicklisp,", "clones, load"], kind="live")
    f.edge([(180, 181), (220, 181)])
    f.box(420, 150, 170, 62, "parts 1 and 2",
          ["run-steps.lisp, one", "SBCL process each"], kind="live")
    f.box(620, 150, 150, 62, "diff",
          ["with .expected;", "exit 1 on a change"], kind="halt")
    f.box(800, 150, 160, 62, "part 3",
          ["3-agent-check.lisp", "via cl-mcp/client"], kind="live")
    f.edge([(390, 181), (420, 181)])
    f.edge([(590, 181), (620, 181)])
    f.edge([(530, 88), (530, 120)], cls="soft")
    f.box(780, 290, 200, 62, "memory server",
          ["run-memory-mcp.sh, with the", "page's add-line settings"],
          kind="virt")
    f.edge([(880, 212), (880, 290)])
    f.label(20, 330, "GitHub's hosted runner runs it on a push or pull "
            "request that touches the guide, on demand, and weekly")
    return f.svg()


# ================================================================ FIG 3
# Publishing.  Row 1 (y 26): what the steps read besides the tree --
# build.json, which the strict build writes, and the destination.  Row
# 2 (y 150): deploy.sh's five steps in a region x 20..980, 160 wide
# with 30 gaps.  Row 3 (y 320): the web server, a host box x 520..980,
# with Apache on the left so readers come in from outside it.
def fig_publish():
    f = Fig("pb", 1190, 450,
            "Publishing: scripts/deploy.sh refuses a dirty tree, builds "
            "strictly, refuses a ref that is not a tag, runs the guide's "
            "check on the commits the build recorded, copies public/ over "
            "SSH into the directory the web server's alias serves beside "
            "WordPress, and then pushes each wiki Home the build wrote to "
            "its GitHub wiki.")
    f.cyl(420, 26, 350, 66, "build/data/build.json",
          ["each repository's ref and SHA, as built"], kind="store")
    f.box(800, 30, 160, 58, "$VGSITE_DEPLOY",
          ["HOST:DIR/, kept outside", "this repository"], kind="note")
    f.cyl(990, 26, 160, 66, "build/wiki/",
          ["each Home, as built"], kind="store")
    f.rect(20, 120, 1150, 124, "rg", rx=8)
    f.label(34, 138, "scripts/deploy.sh, in order, stopping at the first "
            "failure")
    f.box(40, 150, 160, 62, "a clean tree",
          ["git status: publish", "only a commit"], kind="halt")
    f.box(230, 150, 160, 62, "build.sh --strict",
          ["the build above; a", "problem stops it"], kind="live")
    f.box(420, 150, 160, 62, "every ref a tag",
          ["git ls-remote --tags", "for each repository"], kind="halt")
    f.box(610, 150, 160, 62, "check-guide.sh",
          ["the guide, on the", "build's own commits"], kind="halt")
    f.box(800, 150, 160, 62, "rsync",
          ["deletions and renames", "held until the end"], kind="live")
    f.box(990, 150, 160, 62, "push-wikis.sh",
          ["each Home, pushed only", "when it differs"], kind="halt")
    for x in (200, 390, 580, 770, 960):
        f.edge([(x, 181), (x + 30, 181)])
    f.edge([(1070, 92), (1070, 150)])
    # the GitHub wiki
    f.box(990, 326, 160, 58, "GitHub wiki",
          ["REPO.wiki.git, Home.md"], kind="open")
    f.edge([(1070, 212), (1070, 326)])
    f.label(1078, 270, "git push")
    f.edge([(310, 150), (310, 59), (420, 59)])
    f.label(318, 52, "writes")
    f.edge([(500, 92), (500, 150)])
    f.edge([(690, 92), (690, 150)])
    f.edge([(880, 88), (880, 150)], cls="soft")
    # the web server
    f.rect(520, 284, 460, 136, "hostbox", rx=6)
    f.label(534, 302, "the web server for chatsubolabs.com")
    f.box(540, 324, 180, 62, "Apache",
          ["Alias /vivace-graph/ in", "the HTTPS vhost only"],
          kind="live")
    f.cyl(780, 320, 180, 70, "the site's files",
          ["public/, copied; WordPress", "keeps its own docroot"],
          kind="store")
    f.edge([(880, 212), (880, 320)])
    f.label(888, 270, "over SSH")
    f.edge([(780, 355), (720, 355)])
    f.label(750, 348, "files", anchor="middle")
    f.box(300, 326, 170, 58, "readers",
          ["browsers, over HTTPS"], kind="open")
    f.edge([(470, 355), (540, 355)])
    f.label(505, 348, "GET", anchor="middle")
    return f.svg()


FIGURES = [("pipeline", fig_pipeline), ("guide", fig_guide),
           ("publish", fig_publish)]

if __name__ == "__main__":
    write_figures(FIGURES, os.path.dirname(os.path.abspath(__file__)))
