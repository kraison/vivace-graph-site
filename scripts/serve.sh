#!/usr/bin/env bash
#
# Serve the built site as the live host will: public/ at /vivace-graph/
# and the wordmark's font at its WordPress path, from the git-ignored
# dev/serve/.  Run scripts/build.sh first.
#
# Usage:
#   scripts/serve.sh            # http://localhost:8767/vivace-graph/
#   scripts/serve.sh PORT

set -eu

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
PORT="${1:-8767}"
SERVE="$HERE/dev/serve"

if [ ! -f "$HERE/public/index.html" ]; then
  echo "public/ has no site yet: run scripts/build.sh first." >&2
  exit 1
fi

mkdir -p "$SERVE/wp-content/uploads/fonts"
ln -sfn ../../public "$SERVE/vivace-graph"
if [ -f "$HERE/dev/fonts/NEUROPOL.ttf" ]; then
  ln -sf ../../../../fonts/NEUROPOL.ttf \
    "$SERVE/wp-content/uploads/fonts/NEUROPOL.ttf"
else
  echo "No dev/fonts/NEUROPOL.ttf, so the wordmark falls back to" \
       "Avenir Next; README.md, Previewing, says how to fetch it." >&2
fi

echo "Serving http://localhost:$PORT/vivace-graph/"
exec python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$SERVE"
