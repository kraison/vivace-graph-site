;;;; Release notes from each repository's changelog (plan Task 5).

(in-package #:vgsite)

(defun release-notes (text repo-name sha resolver
                      &key (source "CHANGELOG.md"))
  "Return a Markdown page of REPO-NAME's release notes from changelog
TEXT at SHA: front matter titled \"<repo> release notes\", then TEXT
without its first `# ` heading, its links rewritten by RESOLVER.  The
trap: RESOLVER must have been made for SOURCE, or relative links
resolve against the wrong directory."
  (let ((body (cl-ppcre:regex-replace "(?m)^# [^\\n]*\\n?" text "")))
    (format-markdown-page (format nil "~A release notes" repo-name)
                          nil
                          (format nil "~A/~A@~A" repo-name source sha)
                          (rewrite-links body :markdown resolver))))
