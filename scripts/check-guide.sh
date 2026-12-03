#!/usr/bin/env bash
#
# Run the Try it guide from nothing and compare each part's output with
# what its page shows (docs/superpowers/specs/2026-12-03-written-pages-
# design.md, "The guide's check").
#
# Usage:
#   scripts/check-guide.sh                 # in a fresh debian:stable
#   scripts/check-guide.sh --here          # here, in a throwaway HOME;
#                                          # needs SBCL, skips apt
#   ... --pins BUILD_JSON                  # the commits a build resolved
#   ... --parts "1 2 3"                    # which parts (default all)
#
# Exits 0 when every step matched, non-zero at the first difference.

set -eu

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
MODE=container
PINS=""
PARTS="1 2 3"
INSIDE=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --here) MODE=here ;;
    --inside) MODE=here; INSIDE=1 ;;   # in the container; see below
    --pins) PINS="$2"; shift ;;
    --parts) PARTS="$2"; shift ;;
    *) echo "check-guide: unknown argument $1" >&2; exit 2 ;;
  esac
  shift
done

if [ "$MODE" = container ]; then
  # The repository is mounted read-only; a pins file outside it is
  # copied in beside it.
  extra=()
  inner=(--inside --parts "$PARTS")
  if [ -n "$PINS" ]; then
    extra=(-v "$(cd "$(dirname "$PINS")" && pwd -P)/$(basename "$PINS"):/pins.json:ro")
    inner+=(--pins /pins.json)
  fi
  exec docker run --rm -v "$HERE:/site:ro" ${extra[@]+"${extra[@]}"} \
       debian:stable \
       bash /site/scripts/check-guide.sh "${inner[@]}"
fi

if [ -n "$INSIDE" ]; then
  # A fresh container runs as root, with no sudo; the page's commands
  # use sudo, so it passes through.
  printf '#!/bin/sh\nexec "$@"\n' > /usr/local/bin/sudo
  chmod +x /usr/local/bin/sudo
else
  export HOME="$(mktemp -d "${TMPDIR:-/tmp}/check-guide-home.XXXXXX")"
  export XDG_CACHE_HOME="$HOME/.cache"
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/check-guide-work.XXXXXX")"
if [ -z "$INSIDE" ]; then
  trap 'rm -rf "$HOME" "$WORK"' EXIT
fi
step() { printf '\n== %s\n' "$*"; }

# The text of region NAME in FILE: the lines after "# step: NAME" or
# ";;; step: NAME", up to the next marker.  Exits 3 if there is none.
region() {
  awk -v name="$2" '
    /^(# |;;; )step: / {
      sub(/^(# |;;; )step: /, ""); sub(/[ \t\r]+$/, "")
      on = ($0 == name); if (on) found = 1; next
    }
    on { print }
    END { if (!found) exit 3 }' "$1"
}

run_region() {  # FILE NAME, run with bash in $WORK
  step "$1: $2"
  region "$HERE/guide/$1" "$2" > "$WORK/region.sh"
  (cd "$WORK" && bash -eu "$WORK/region.sh")
}

if [ -n "$INSIDE" ]; then
  run_region install.sh sbcl
else
  command -v sbcl > /dev/null ||
    { echo "check-guide: --here needs sbcl on PATH" >&2; exit 2; }
  step "install.sh: sbcl (skipped here)"
fi
run_region install.sh quicklisp

step "pins"
if [ -n "$PINS" ]; then
  "$HERE/scripts/pins.sh" "$PINS" > "$WORK/all-pins"
else
  "$HERE/scripts/pins.sh" > "$WORK/all-pins"
fi
# Only the repositories the guide clones (guide/repos.txt).
awk 'NR == FNR { if ($1 != "") want[$1] = 1; next } want[$1]' \
    "$HERE/guide/repos.txt" "$WORK/all-pins" > "$WORK/pins"
cat "$WORK/pins"
[ "$(wc -l < "$WORK/pins")" -eq "$(grep -c . "$HERE/guide/repos.txt")" ] ||
  { echo "check-guide: a repository in guide/repos.txt has no pin" >&2
    exit 1; }

step "install.sh: clones"
region "$HERE/guide/install.sh" clones > "$WORK/region.sh"
(cd "$WORK" && bash -eu "$WORK/region.sh" < "$WORK/pins")
run_region install.sh load

# A Lisp part: run its script step by step and compare with the
# expected output its page shows.
lisp_part() {  # SCRIPT
  step "$1"
  sbcl --dynamic-space-size 4096 --script "$HERE/guide/run-steps.lisp" \
       "$HERE/guide/$1" > "$WORK/$1.out" 2> "$WORK/$1.err" || true
  if ! diff -u "$HERE/guide/$1.expected" "$WORK/$1.out"; then
    echo "check-guide: $1 printed something its page does not show" >&2
    tail -20 "$WORK/$1.err" >&2
    exit 1
  fi
}

for part in $PARTS; do
  case "$part" in
    1) lisp_part 1-graph.lisp ;;
    2) lisp_part 2-rules.lisp ;;
    3) run_region 3-agent.sh build
       step "3-agent-check.lisp"
       sbcl --dynamic-space-size 4096 --script \
            "$HERE/guide/3-agent-check.lisp" ;;
    *) echo "check-guide: no part $part" >&2; exit 2 ;;
  esac
done

step "the guide matched"
