#!/usr/bin/env bash
#
# Build the site: fetch every repository in site.sexp, place its pages,
# release notes and API reference, run Hugo into public/, and check the
# result.  Exits 0 only when the checks find nothing.
#
# Usage:
#   scripts/build.sh            # the word check is skipped without
#                               # $VGSITE_WORDS, with a warning
#   scripts/build.sh --strict   # a missing word list is a problem
#
# $VGSITE_WORDS is a colon-separated list of word lists kept outside
# this repository; $VGSITE_CACHE overrides the fetch cache.

set -u

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
NEED="0.171"

have="$(hugo version 2>/dev/null | sed -E 's/^hugo v([0-9]+\.[0-9]+).*/\1/')"
if [ -z "$have" ]; then
  echo "build.sh: hugo not found; Hugo $NEED or later is needed" >&2
  exit 2
fi
if [ "$(printf '%s\n%s\n' "$NEED" "$have" | sort -V | head -1)" != "$NEED" ]
then
  echo "build.sh: Hugo $have is older than $NEED" >&2
  exit 2
fi

STRICT=nil
[ "${1:-}" = "--strict" ] && STRICT=t

# The checkout's own directory only, not a tree: build/src holds the
# fetched repositories, whose .asd files must not be found here.
export CL_SOURCE_REGISTRY="$HERE/:"

exec sbcl --dynamic-space-size 2048 --non-interactive \
  --eval '(require :asdf)' \
  --eval '(ql:quickload :vgsite :silent t)' \
  --eval "(uiop:quit (if (vgsite:build :root \"$HERE/\" :strict $STRICT)
                         1 0))"
