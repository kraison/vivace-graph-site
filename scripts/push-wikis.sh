#!/usr/bin/env bash
#
# Push each wiki Home a build wrote to its repository's GitHub wiki
# (#9).  deploy.sh runs it after the copy.  A repository has a Home
# when its manifest entry names a :wiki template; the build writes it to
# ROOT/build/wiki/NAME/Home.md, and its wiki is the repository's URL
# plus .wiki.git.  A Home that matches the wiki's is not pushed.
#
# Usage:
#   scripts/push-wikis.sh [--dry-run] [ROOT]
#
# ROOT is a built checkout, this one by default.  --dry-run shows what
# would change and pushes nothing.

set -eu -o pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
DRYRUN=

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) DRYRUN=1; shift ;;
    -*) echo "push-wikis.sh: unknown argument $1" >&2; exit 2 ;;
    *) break ;;
  esac
done
ROOT="$(cd "${1:-$HERE}" && pwd -P)"
SITE="$(git -C "$HERE" rev-parse --short HEAD)"

WIKIS="$(mktemp -d)"
trap 'rm -rf "$WIKIS"' EXIT

python3 -I -c '
import json, sys
for r in json.load(open(sys.argv[1]))["repos"]:
    print(r["name"], r["url"], r["ref"])' "$ROOT/build/data/build.json" |
while read -r name url ref; do
  home="$ROOT/build/wiki/$name/Home.md"
  [ -f "$home" ] || continue
  wiki="$WIKIS/$name"
  # stdin from /dev/null: git must not read the loop's input.
  git clone -q --depth 1 "$url.wiki.git" "$wiki" < /dev/null
  cp "$home" "$wiki/Home.md"
  git -C "$wiki" add Home.md
  if git -C "$wiki" diff --cached --quiet < /dev/null; then
    echo "$name: the wiki's Home is current"
  elif [ -n "$DRYRUN" ]; then
    git -C "$wiki" --no-pager diff --cached --stat < /dev/null
    echo "$name: dry run; the wiki's Home not pushed"
  else
    git -C "$wiki" commit -q \
      -m "Home for $name $ref, from the site at $SITE" < /dev/null
    git -C "$wiki" push -q origin HEAD < /dev/null
    echo "$name: the wiki's Home pushed for $ref"
  fi
done
