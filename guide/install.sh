# The Try it guide's install, one step per region.  content/try/_index.md
# shows each region; scripts/check-guide.sh runs each region's text as
# it stands, so the page and the check cannot disagree.  The clones
# region reads "NAME URL SHA" lines (scripts/pins.sh) on its input; the
# page shows the same clones from the build's data instead.

# step: sbcl
sudo apt-get update
sudo apt-get install -y sbcl git curl ca-certificates

# step: quicklisp
curl -fsSO https://beta.quicklisp.org/quicklisp.lisp
sbcl --non-interactive --load quicklisp.lisp \
     --eval '(quicklisp-quickstart:install)' \
     --eval '(ql-util:without-prompting (ql:add-to-init-file))'

# step: clones
mkdir -p ~/quicklisp/local-projects
cd ~/quicklisp/local-projects
while read -r name url sha; do
  git clone -q "$url" "$name"
  git -C "$name" checkout -q "$sha"
done

# step: load
sbcl --dynamic-space-size 4096 --non-interactive \
     --eval '(ql:quickload (list :graph-db/core :graph-db/algorithms
                                 :graph-db/rules))'
