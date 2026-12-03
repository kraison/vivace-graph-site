;;;; Placing pages and rewriting links (plan Task 3).

(in-package #:vgsite-tests)

(def-suite content-tests :in vgsite-tests)
(in-suite content-tests)

(defparameter *test-sha*
  "0123456789abcdef0123456789abcdef01234567")

(defun table-resolver (&rest pairs)
  "Build a resolver function from alternating PATH and URL strings.
Returns a one-argument function mapping PATH to URL, signalling an error
if an unexpected path is looked up."
  (let ((table (make-hash-table :test 'equal)))
    (loop for (k v) on pairs by #'cddr
          do (setf (gethash k table) v))
    (lambda (path)
      (or (gethash path table)
          (error "unexpected path in table-resolver: ~S" path)))))

(defun write-tree-file (root rel-path content)
  "Write CONTENT as UTF-8 to REL-PATH under directory ROOT and return its
pathname.  REL-PATH must be a relative Unix path string."
  (let ((path (merge-pathnames (uiop:parse-unix-namestring rel-path)
                               (uiop:ensure-directory-pathname root))))
    (ensure-directories-exist path)
    (with-open-file (s path :direction :output :if-exists :supersede
                            :external-format :utf-8)
      (write-string content s))
    path))

(test page-url-handles-slug-and-index
  (let ((site (vgsite::make-site :base-url "https://example.org/site/")))
    (is (equal "https://example.org/site/docs/rules/"
               (page-url site (vgsite::make-page-spec
                               :source "docs/rules.md"
                               :section "docs"
                               :slug "rules"))))
    (is (equal "https://example.org/site/libraries/lib/"
               (page-url site (vgsite::make-page-spec
                               :source "README.md"
                               :section "libraries/lib"
                               :slug "_index"))))))

(test markdown-link-to-a-published-page
  (let ((res (table-resolver "rules.md"
                             "https://example.org/site/docs/rules/")))
    (is (equal "See [r](https://example.org/site/docs/rules/)."
               (rewrite-links "See [r](rules.md)." :markdown res)))))

(test fragment-is-kept
  (let ((res (table-resolver "rules.md"
                             "https://example.org/site/docs/rules/")))
    (is (equal "[r](https://example.org/site/docs/rules/#forward-rules)"
               (rewrite-links "[r](rules.md#forward-rules)"
                              :markdown res)))))

(test unpublished-file-goes-to-github
  (let* ((site (vgsite::make-site :base-url "https://example.org/site/"))
         (repo (vgsite::make-repo
                :name "vivace-graph"
                :url "https://github.com/kraison/vivace-graph"
                :ref "main"))
         (published (make-hash-table :test 'equal))
         (res (make-resolver site repo *test-sha* "docs/a.md" published))
         (expected (format nil "[s](https://github.com/kraison/~A/blob/~A/~A)"
                           "vivace-graph" *test-sha* "tests/x.lisp")))
    (is (equal expected
               (rewrite-links "[s](../tests/x.lisp)" :markdown res)))))

(test image-to-an-asset
  (let* ((base "https://example.org/site/")
         (site (vgsite::make-site :base-url base))
         (repo (vgsite::make-repo
                :name "vivace-graph"
                :url "https://github.com/kraison/vivace-graph"
                :ref "main"))
         (published (make-hash-table :test 'equal))
         (asset-url (concatenate
                     'string base
                     "src/vivace-graph/docs/architecture/system.svg")))
    (setf (gethash "vivace-graph:docs/architecture/system.svg" published)
          asset-url)
    (let ((res (make-resolver site repo *test-sha*
                              "docs/architecture.md" published)))
      (is (equal (format nil "![f](~A)" asset-url)
                 (rewrite-links "![f](architecture/system.svg)"
                                :markdown res))))))

(test absolute-and-anchor-links-untouched
  (let ((forbid (lambda (path)
                  (error "resolver should not be called on ~S" path)))
        (md (concatenate 'string
                         "[a](https://example.org/x) "
                         "[b](http://example.org/y) "
                         "[c](mailto:info@example.org) "
                         "[d](#local-anchor) "
                         "`[e](rules.md)`"))
        (org (concatenate 'string
                          "[[https://example.org/x][a]] "
                          "[[mailto:info@example.org][b]] "
                          "[[#local-anchor][c]] "
                          "[[*Section][d]] "
                          "[[Plain Heading]]")))
    (is (equal md (rewrite-links md :markdown forbid)))
    (is (equal org (rewrite-links org :org forbid)))))

(test org-file-link
  (let* ((site (vgsite::make-site :base-url "https://example.org/site/"))
         (repo (vgsite::make-repo
                :name "vivace-graph"
                :url "https://github.com/kraison/vivace-graph"
                :ref "main"))
         (published (make-hash-table :test 'equal))
         (res (make-resolver site repo *test-sha* "docs/" published))
         (expected (format nil "[[https://github.com/kraison/~A/~A/~A][~A]]"
                           "vivace-graph"
                           (format nil "blob/~A" *test-sha*)
                           "docs/perf-baselines.md" "baselines")))
    (is (equal expected
               (rewrite-links "[[file:perf-baselines.md][baselines]]"
                              :org res)))))

(test org-bare-and-relative-links
  (let ((res (table-resolver
              "rules.md" "https://example.org/site/docs/rules/")))
    (is (equal "[[https://example.org/site/docs/rules/]]"
               (rewrite-links "[[file:rules.md]]" :org res)))
    (is (equal "[[https://example.org/site/docs/rules/#sec][Rules]]"
               (rewrite-links "[[rules.md#sec][Rules]]" :org res)))))

(test percent-encoded-path
  (let ((res (table-resolver
              "my file.md" "https://example.org/site/docs/my-file/")))
    (is (equal "[x](https://example.org/site/docs/my-file/)"
               (rewrite-links "[x](my%20file.md)" :markdown res)))
    (is (equal "[x](https://example.org/site/docs/my-file/#top)"
               (rewrite-links "[x](my%20file.md#top)" :markdown res)))
    (is (equal "[x](https://example.org/site/docs/my-file/#top)"
               (rewrite-links "[x](my file.md#top)" :markdown res)))))

(test place-pages-writes-front-matter
  (with-temp-dir (tmp)
    (let* ((src-dir (merge-pathnames "src/" tmp))
           (content-dir (merge-pathnames "content/" tmp))
           (static-dir (merge-pathnames "static/" tmp))
           (site (vgsite::make-site :base-url "https://example.org/site/"))
           (repo (vgsite::make-repo
                  :name "lib"
                  :url "https://github.com/kraison/lib"
                  :ref "main"
                  :pages (list
                          (vgsite::make-page-spec
                           :source "docs/guide.md"
                           :section "libraries/lib"
                           :slug "guide"
                           :weight 2)
                          (vgsite::make-page-spec
                           :source "docs/manual.org"
                           :section "libraries/lib"
                           :slug "manual"
                           :title "The Manual"
                           :weight 3
                           :split :chapters)))))
      (write-tree-file src-dir "docs/guide.md"
                       (format nil "# User Guide~%~%Body text.~%"))
      (write-tree-file src-dir "docs/manual.org"
                       (format nil "#+TITLE: Old Title~%* Intro~%Hello.~%"))
      (let ((written (place-pages site repo *test-sha*
                                  src-dir content-dir static-dir)))
        (is (= 2 (length written)))
        (let* ((md-path (merge-pathnames "libraries/lib/guide.md"
                                         content-dir))
               (org-path (merge-pathnames "libraries/lib/manual.org"
                                          content-dir))
               (md-lines (uiop:read-file-lines md-path))
               (org-lines (uiop:read-file-lines org-path)))
          (is (equal "---" (first md-lines)))
          (is (equal "title: \"User Guide\"" (second md-lines)))
          (is (equal "weight: 2" (third md-lines)))
          (is (equal (format nil "source: lib/docs/guide.md@~A" *test-sha*)
                     (fourth md-lines)))
          (is (equal "---" (fifth md-lines)))
          (is (equal "#+TITLE: The Manual" (first org-lines)))
          (is (equal "#+WEIGHT: 3" (second org-lines)))
          (is (equal (format nil "#+SOURCE: lib/docs/manual.org@~A"
                             *test-sha*)
                     (third org-lines)))
          (is (not (member "#+TITLE: Old Title" org-lines
                           :test #'string=))))))))

(test place-pages-resolves-forward-links-and-copies-assets
  (with-temp-dir (tmp)
    (let* ((src-dir (merge-pathnames "src/" tmp))
           (content-dir (merge-pathnames "content/" tmp))
           (static-dir (merge-pathnames "static/" tmp))
           (site (vgsite::make-site :base-url "https://example.org/site/"))
           (repo (vgsite::make-repo
                  :name "lib"
                  :url "https://github.com/kraison/lib"
                  :ref "main"
                  :pages (list
                          (vgsite::make-page-spec
                           :source "README.md"
                           :section "libraries/lib"
                           :slug "_index"
                           :title "lib")
                          (vgsite::make-page-spec
                           :source "docs/*.md"
                           :section "libraries/lib"))
                  :assets '("docs/img/*.svg"))))
      (write-tree-file
       src-dir "README.md"
       (format nil
               "# lib~%~%See [later](docs/zeta.md#s) and ![d](~A).~%"
               "docs/img/a.svg"))
      (write-tree-file src-dir "docs/zeta.md"
                       (format nil "# Zeta~%~%Details.~%"))
      (write-tree-file src-dir "docs/img/a.svg" "<svg/>")
      (place-pages site repo *test-sha* src-dir content-dir static-dir)
      (let ((index-text (uiop:read-file-string
                         (merge-pathnames "libraries/lib/_index.md"
                                          content-dir)))
            (copied-svg (merge-pathnames "src/lib/docs/img/a.svg"
                                         static-dir)))
        (is (probe-file copied-svg))
        (is (search "[later](https://example.org/site/libraries/lib/zeta/#s)"
                    index-text))
        (is (search "![d](https://example.org/site/src/lib/docs/img/a.svg)"
                    index-text))))))
