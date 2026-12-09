;;;; Reading the manifest (plan Task 1).

(in-package #:vgsite-tests)

(def-suite manifest-tests :in vgsite-tests)
(in-suite manifest-tests)

(defparameter *minimal-manifest*
  "(:base-url \"https://example.org/site/\"
    :public-repos (\"lib\")
    :repos ((:name \"lib\" :url \"https://github.com/kraison/lib\"
             :ref \"main\"
             :pages ((\"README.md\" :section \"libraries/lib\"
                                  :slug \"_index\" :title \"lib\")
                     (\"docs/agent-memory.md\" :section \"libraries/lib\")
                     (\"docs/*.md\" :section \"libraries/lib\"))
             :changelog \"CHANGELOG.md\")))")

(test reads-a-minimal-manifest
  (with-temp-file (path *minimal-manifest*)
    (let* ((site (read-manifest path))
           (repo (first (site-repos site))))
      (is (equal "https://example.org/site/" (site-base-url site)))
      (is (equal '("lib") (site-public-repos site)))
      (is (equal "lib" (repo-name repo)))
      (is (equal "main" (repo-ref repo)))
      (is (equal "CHANGELOG.md" (repo-changelog repo)))
      (is (null (repo-wiki repo)))
      (is (= 3 (length (repo-pages repo))))
      (is (equal "libraries/lib"
                 (page-spec-section (first (repo-pages repo)))))
      (is (eq repo (find-repo site "lib"))))))

(test manifest-reads-wiki-template
  (with-temp-file (path "(:base-url \"https://e.org/\"
                          :repos ((:name \"a\" :url \"u\" :ref \"r\"
                                   :wiki \"wiki/a/Home.md\")))")
    (is (string= "wiki/a/Home.md"
                 (repo-wiki (find-repo (read-manifest path) "a"))))))

(test manifest-rejects-invalid-wiki-template
  (dolist (value '(42 "" nil))
    (with-temp-file (path (format nil "(:base-url \"https://e.org/\"
                                       :repos ((:name \"a\" :url \"u\"
                                                :ref \"r\" :wiki ~S)))"
                                  value))
      (signals manifest-error (read-manifest path)))))

(test manifest-rejects-wiki-outside-the-site
  ;; A template is pushed to a public wiki: it must come from here.
  (dolist (value '("/etc/Home.md" "../Home.md" "wiki/../../Home.md"))
    (with-temp-file (path (format nil "(:base-url \"https://e.org/\"
                                       :repos ((:name \"a\" :url \"u\"
                                                :ref \"r\" :wiki ~S)))"
                                  value))
      (signals manifest-error (read-manifest path)))))

(test defaults-slug-from-file-name
  (with-temp-file (path *minimal-manifest*)
    (let ((pages (repo-pages (first (site-repos (read-manifest path))))))
      (is (equal "_index" (page-spec-slug (first pages))))
      (is (equal "agent-memory" (page-spec-slug (second pages))))
      ;; A glob's slug is each matched file's, set when it expands.
      (is (null (page-spec-slug (third pages)))))))

(test refuses-a-repo-without-a-ref
  (with-temp-file (path "(:base-url \"https://e.org/\"
                          :repos ((:name \"a\" :url \"u\")))")
    (signals manifest-error (read-manifest path))))

(test refuses-a-duplicate-repo-name
  (with-temp-file (path "(:base-url \"https://e.org/\"
                          :repos ((:name \"a\" :url \"u\" :ref \"r\")
                                  (:name \"a\" :url \"v\" :ref \"r\")))")
    (signals manifest-error (read-manifest path))))

(test refuses-an-unknown-key
  (with-temp-file (path "(:base-url \"https://e.org/\"
                          :repos ((:name \"a\" :url \"u\" :ref \"r\"
                                   :branch \"x\")))")
    (signals manifest-error (read-manifest path))))

(test refuses-a-page-without-a-section
  (with-temp-file (path "(:base-url \"https://e.org/\"
                          :repos ((:name \"a\" :url \"u\" :ref \"r\"
                                   :pages ((\"README.md\")))))")
    (signals manifest-error (read-manifest path))))

(defvar *read-eval-probe* nil
  "Set by a #. form in a manifest if the reader ever evaluates one.")

(test refuses-read-eval
  ;; The probe, not the condition, tells: a wrapped reader error and an
  ;; evaluated form would both end in MANIFEST-ERROR.
  (setf *read-eval-probe* nil)
  ;; Qualified: the manifest is read in KEYWORD, where a bare SETF is
  ;; :SETF and the form could never run (lisp-traps memory).
  (with-temp-file (path "#.(cl:setf vgsite-tests::*read-eval-probe* cl:t)")
    (signals manifest-error (read-manifest path))
    (is (null *read-eval-probe*))))

(test brace-glob-has-no-default-slug
  ;; A {a,b} source is a glob, so each match gets its own slug later.
  (with-temp-file (path "(:base-url \"https://e.org/\"
                          :repos ((:name \"a\" :url \"u\" :ref \"r\"
                                   :pages ((\"docs/{x,y}.md\"
                                            :section \"s\")))))")
    (is (null (page-spec-slug
               (first (repo-pages (first (site-repos
                                          (read-manifest path))))))))))
