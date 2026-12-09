;;;; Wiki Home templates and links.

(in-package #:vgsite-tests)

(def-suite wiki-tests :in vgsite-tests)
(in-suite wiki-tests)

(test wiki-replaces-home-tokens
  (is (string= "1.0 v1.0 site repo repo site v1.0 1.0"
               (render-wiki-home
                (concatenate 'string "{{version}} {{tag}} {{site}} {{repo}} "
                             "{{repo}} {{site}} {{tag}} {{version}}")
                :version "1.0" :tag "v1.0" :site "site" :repo "repo"))))

(test wiki-rejects-unknown-token
  (signals wiki-error (render-wiki-home "{{release}}"))
  (is (search "{{release}}"
              (handler-case (render-wiki-home "{{release}}")
                (wiki-error (e) (princ-to-string e))))))

(test wiki-preserves-loose-braces
  (let ((text "a { b {x} c {{ d"))
    (is (string= text (render-wiki-home text)))))

(test wiki-ref-version
  (is (string= "5.2.1" (wiki-version "v5.2.1")))
  (is (string= "5.2.1" (wiki-version "5.2.1")))
  (is (string= "vnext" (wiki-version "vnext")))
  (is (string= "main" (wiki-version "main"))))

(test wiki-checks-inline-links
  (with-temp-dir (public)
    (with-temp-dir (src)
      (with-temp-file (file "fixture")
        (dolist (path '("index.html" "try/index.html" "index.xml"))
          (let ((target (merge-pathnames path public)))
            (ensure-directories-exist target)
            (uiop:copy-file file target)))
        (let ((target (merge-pathnames "tests/README.md" src)))
          (ensure-directories-exist target)
          (uiop:copy-file file target)))
      (ensure-directories-exist (merge-pathnames "docs/" src))
      (let ((site "https://example.org/site/")
            (repo "https://github.com/o/r")
            (label "build/wiki/r/Home.md"))
        (flet ((check (text)
                 (check-wiki-links text :label label :site-url site
                                   :repo-url repo :ref "v1.0.0"
                                   :public-dir public :src-dir src)))
          (is (null
               (check
                (format nil "[Home](~A) [Try](~Atry/)~%~
                             [Install](~Atry/#install)~%~
                             [Feed](~Aindex.xml?lang=en \"RSS\")~%~
                             [Tests](~A/blob/v1.0.0/tests/README.md)~%~
                             [Docs](~A/tree/v1.0.0/docs)~%~
                             [Source](~A/tree/v1.0.0) [Issues](~A/issues)~%~
                             [Elsewhere](https://elsewhere.example/x/)"
                        site site site site repo repo repo repo))))
          (let* ((paths (list (concatenate 'string site "nowhere/")
                              (concatenate 'string site "missing.xml")
                              "docs/missing.md" "nope"
                              "tests/README.md/"))
                 (problems
                   (check (format nil "[Nowhere](~A) [Missing](~A)~%~
                                       [File](~A/blob/v1.0.0/~A)~%~
                                       [Tree](~A/tree/v1.0.0/~A)~%~
                                       [Slash](~A/blob/v1.0.0/~A)"
                                  (first paths) (second paths)
                                  repo (third paths) repo (fourth paths)
                                  repo (fifth paths)))))
            (is (= 5 (length problems)))
            (loop for problem in problems
                  for path in paths
                  do (is (uiop:string-prefix-p
                          (concatenate 'string label ": ") problem))
                     (is (search path problem)))))))))

(test wiki-renders-real-template
  (let* ((path (asdf:system-relative-pathname
                :vgsite "wiki/vivace-graph/Home.md"))
         (text (render-wiki-home
                (uiop:read-file-string path :external-format :utf-8)
                :version "5.2.1" :tag "v5.2.1"
                :site "https://example.org/site/"
                :repo "https://github.com/kraison/vivace-graph")))
    (is (null (search "{{" text)))))
