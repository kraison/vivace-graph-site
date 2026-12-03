#!/usr/bin/env bash
#
# Run vgsite's FiveAM tests in a fresh SBCL, with this checkout first on
# ASDF's source registry, so a worktree tests its own tree.
#
# Usage:
#   scripts/run-tests.sh            # the whole suite
#   scripts/run-tests.sh NAME       # one test or sub-suite
#
# Exits 0 when every check passed and 1 otherwise.

set -u

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
# The checkout's directory only, not a tree: build/src holds the
# fetched repositories, whose .asd files must not be found here.
export CL_SOURCE_REGISTRY="$HERE/:"
TARGET="${1:-vgsite-tests}"

exec sbcl --dynamic-space-size 2048 --non-interactive \
  --eval '(require :asdf)' \
  --eval '(ql:quickload :vgsite/tests :silent t)' \
  --eval "(uiop:quit
            (let ((name (find-symbol (string-upcase \"$TARGET\")
                                     :vgsite-tests)))
              (if (and name (fiveam:run! name)) 0 1)))"
