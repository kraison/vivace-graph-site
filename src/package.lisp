;;;; The vgsite package.

(defpackage #:vgsite
  (:use #:cl)
  (:export
   ;; manifest
   #:read-manifest
   #:manifest-error
   #:site #:site-base-url #:site-public-repos #:site-repos
   #:repo #:repo-name #:repo-url #:repo-ref #:repo-pages #:repo-assets
   #:repo-changelog #:repo-wiki #:repo-api
   #:page-spec #:page-spec-source #:page-spec-section #:page-spec-slug
   #:page-spec-title #:page-spec-weight #:page-spec-split
   #:find-repo
   ;; fetch
   #:fetch-source
   #:fetch-error
   #:cache-dir
   ;; org-split
   #:add-heading-ids
   #:split-org
   ;; checks
   #:load-words #:check-site
   ;; apiref
   #:generate-api
   #:apiref-error
   #:escape-markdown
   ;; content
   #:page-url
   #:rewrite-links
   #:make-resolver
   #:place-pages
   ;; changelog
   #:release-notes
   ;; highlight
   #:highlight-lisp
   #:highlight-site
   ;; wiki
   #:wiki-error #:wiki-version #:render-wiki-home #:check-wiki-links
   ;; build
   #:build #:build-error
   ;; pins
   #:manifest-pins #:write-pins #:pins-error))
