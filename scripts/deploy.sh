#!/usr/bin/env bash
#
# Build the site from its manifest and publish it (#4; the website
# design's "Deploy").  In order, stopping at the first failure: a clean
# tree, a strict build, every repository at a tag, the guide's check
# on the build's own commits, public/ copied to $VGSITE_DEPLOY, then
# each wiki Home the build wrote pushed to its GitHub wiki (#9).
#
# Usage:
#   scripts/deploy.sh             # the guide's check in a container
#   scripts/deploy.sh --here      # ... here (check-guide.sh --here)
#   scripts/deploy.sh --dry-run   # all but the copy and the wiki
#                                 # pushes; rsync and git list them
#
# $VGSITE_DEPLOY is rsync's destination, HOST:DIR/, kept outside this
# public repository; $VGSITE_WORDS is as for build.sh.

set -eu -o pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
GUIDE=()
DRY=()
DRYRUN=

while [ "$#" -gt 0 ]; do
  case "$1" in
    --here) GUIDE=(--here) ;;
    --dry-run) DRY=(--dry-run --itemize-changes); DRYRUN=1 ;;
    *) echo "deploy.sh: unknown argument $1" >&2; exit 2 ;;
  esac
  shift
done

case "${VGSITE_DEPLOY:-}" in
  */) ;;
  *) echo "deploy.sh: set VGSITE_DEPLOY to rsync's destination," \
          "HOST:DIR/, ending in /" >&2
     exit 2 ;;
esac

step() { printf '\n== deploy: %s\n' "$*"; }
cd "$HERE"

step "a clean tree"
if [ -n "$(git status --porcelain)" ]; then
  echo "deploy.sh: uncommitted changes; publish only a commit" >&2
  exit 1
fi
COMMIT="$(git rev-parse --short HEAD)"
echo "site commit $COMMIT"

step "a strict build"
scripts/build.sh --strict

step "every repository at a tag"
python3 -I -c '
import json, sys
for r in json.load(open(sys.argv[1]))["repos"]:
    print(r["name"], r["url"], r["ref"])' build/data/build.json |
while read -r name url ref; do
  if git ls-remote --exit-code --tags "$url" "refs/tags/$ref" > /dev/null
  then
    echo "$name $ref"
  else
    echo "deploy.sh: $name is at $ref, not a tag; publish only" \
         "from tags" >&2
    exit 1
  fi
done

step "the guide, on the build's commits"
scripts/check-guide.sh ${GUIDE[@]+"${GUIDE[@]}"} \
  --pins "$HERE/build/data/build.json"

step "copy to $VGSITE_DEPLOY"
# Deletions and renames wait until every file has arrived, so a reader
# sees the old site or the new one, not a mix, for all but an instant.
rsync -rlt --delete-delay --delay-updates --chmod=D755,F644 \
  ${DRY[@]+"${DRY[@]}"} "$HERE/public/" "$VGSITE_DEPLOY"

step "the wikis"
# After the copy, since a wiki Home links to the site's pages.
scripts/push-wikis.sh ${DRYRUN:+--dry-run} "$HERE"

if [ -n "$DRYRUN" ]; then
  echo "deploy.sh: dry run; nothing copied"
else
  echo "deploy.sh: published site commit $COMMIT"
fi
