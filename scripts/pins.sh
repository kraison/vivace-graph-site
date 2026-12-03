#!/usr/bin/env bash
#
# Print the site's repository pins as NAME URL SHA lines.
#
# Usage:
#   scripts/pins.sh             # resolve refs in site.sexp
#   scripts/pins.sh BUILD_JSON  # read pins from a build.json file

set -eu

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
export CL_SOURCE_REGISTRY="$HERE/:"

if [ "$#" -eq 0 ]; then
  exec sbcl --noinform --non-interactive \
    --eval '(require :asdf)' \
    --eval '(ql:quickload :vgsite :silent t)' \
    --eval "(vgsite:write-pins
              (vgsite:manifest-pins
                (vgsite:read-manifest \"$HERE/site.sexp\"))
              *standard-output*)"
elif [ "$#" -eq 1 ]; then
  BUILD_JSON="$1"
  exec sbcl --noinform --non-interactive \
    --eval '(require :asdf)' \
    --eval '(ql:quickload :vgsite :silent t)' \
    --eval "(let ((text (uiop:read-file-string \"$BUILD_JSON\"))
                  (re \"\\\"name\\\"\\\\s*:\\\\s*\\\"([^\\\"]+)\\\"\\\\s*,\\\\s*\\\"url\\\"\\\\s*:\\\\s*\\\"([^\\\"]+)\\\"\\\\s*,\\\\s*\\\"ref\\\"\\\\s*:\\\\s*\\\"[^\\\"]+\\\"\\\\s*,\\\\s*\\\"sha\\\"\\\\s*:\\\\s*\\\"([^\\\"]+)\\\"\"))
              (cl-ppcre:do-register-groups (name url sha) (re text)
                (format t \"~A ~A ~A~%\" name url sha)))"
else
  echo "Usage: scripts/pins.sh [BUILD_JSON]" >&2
  exit 2
fi
