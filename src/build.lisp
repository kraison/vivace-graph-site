;;;; The build: fetch, place, generate, run Hugo, check (plan Task 8).

(in-package #:vgsite)

(define-condition build-error (error)
  ((message :initarg :message :reader build-error-message))
  (:report (lambda (c s) (write-string (build-error-message c) s))))

(defun words-from-env ()
  "The word-list pathnames named by $VGSITE_WORDS, colon-separated, or
NIL when it is unset or empty."
  (let ((env (uiop:getenvp "VGSITE_WORDS")))
    (when env
      (mapcar #'uiop:parse-native-namestring
              (remove "" (uiop:split-string env :separator '(#\:))
                      :test #'string=)))))

(defun clean-directory (dir)
  "Delete DIR's tree if it exists and create it empty.  Returns DIR as a
directory pathname."
  (let ((dir (uiop:ensure-directory-pathname dir)))
    (uiop:delete-directory-tree dir :validate t :if-does-not-exist :ignore)
    (ensure-directories-exist dir)
    dir))

(defun repo-src-dir (src-root repo)
  "Where REPO's tree is fetched: SRC-ROOT/<name>/."
  (merge-pathnames (format nil "~A/" (repo-name repo)) src-root))

(defun run-hugo (root public)
  "Run Hugo on the site at ROOT into PUBLIC, always as production, so an
exported HUGO_ENVIRONMENT cannot publish config/development/.  Signals
BUILD-ERROR with Hugo's last lines if it exits non-zero."
  (multiple-value-bind (out err code)
      (uiop:run-program (list "hugo" "--source" (uiop:native-namestring root)
                              "--destination"
                              (uiop:native-namestring public)
                              "--environment" "production")
                        :output :string :error-output :string
                        :ignore-error-status t)
    (unless (zerop code)
      (error 'build-error
             :message (format nil "hugo exited ~D:~%~A~A" code
                              (last-lines out 20) (last-lines err 20))))))

(defun write-build-info (path shas)
  "Write SHAS, a list of (repo sha), to PATH as one readable form: a
list of (:name :ref :sha) plists, in manifest order."
  (with-open-file (s path :direction :output :if-exists :supersede
                          :external-format :utf-8)
    (with-standard-io-syntax
      (let ((*print-pretty* t) (*print-right-margin* 78))
        (prin1 (loop for (repo sha) in shas
                     collect (list :name (repo-name repo)
                                   :ref (repo-ref repo) :sha sha))
               s)
        (terpri s)))))

(defun write-build-json (path shas)
  "Write SHAS, a list of (repo sha), to PATH as JSON for the theme's
footer: {\"repos\": [{\"name\", \"url\", \"ref\", \"sha\"}, ...]} in
manifest order.  YAML-QUOTE's escapes are valid JSON."
  (with-open-file (s path :direction :output :if-exists :supersede
                          :external-format :utf-8)
    (write-string "{\"repos\": [" s)
    (loop for (repo sha) in shas
          for first = t then nil
          do (format s "~:[, ~;~]{\"name\": ~A, \"url\": ~A, ~
                        \"ref\": ~A, \"sha\": ~A}"
                     first (yaml-quote (repo-name repo))
                     (yaml-quote (repo-url repo))
                     (yaml-quote (repo-ref repo)) (yaml-quote sha)))
    (format s "]}~%")))

(defun build-wiki-home (root site repo public src-dir)
  "Write REPO's wiki Home and return its problems."
  (let* ((name (repo-name repo))
         (path (repo-wiki repo))
         (template (merge-pathnames path root))
         (output (format nil "build/wiki/~A/Home.md" name))
         (ref (repo-ref repo))
         (site-url (site-base-url site))
         (repo-url (repo-url repo)))
    (unless (uiop:file-exists-p template)
      (return-from build-wiki-home
        (list (format nil "site.sexp: repo ~A: no wiki template ~A"
                      name path))))
    (handler-case
        (let ((text (render-wiki-home
                     (uiop:read-file-string template :external-format :utf-8)
                     :version (wiki-version ref) :tag ref
                     :site site-url :repo repo-url)))
          (write-content-file root output text)
          (check-wiki-links text :label output :site-url site-url
                            :repo-url repo-url :ref ref :public-dir public
                            :src-dir src-dir))
      (wiki-error (e)
        (list (format nil "site.sexp: repo ~A: ~A" name e))))))

(defun build (&key (manifest "site.sexp") (root ".") strict
                (words (words-from-env)) (cache (cache-dir)))
  "Build the site at ROOT from its MANIFEST: fetch every repository into
build/src/, place pages, release notes and the API reference under
build/content/, run Hugo into public/, highlight its code, check the
result, and write and check each wiki Home under build/wiki/.  Returns
the problems as strings, NIL when the site is good.  The trap: without
WORDS the word check is skipped with a warning; STRICT makes that a
problem."
  (let* ((root (uiop:ensure-directory-pathname
                (uiop:ensure-absolute-pathname root (uiop:getcwd))))
         (site (read-manifest (merge-pathnames manifest root)))
         (build-dir (merge-pathnames "build/" root))
         (src-root (merge-pathnames "src/" build-dir))
         (content (clean-directory (merge-pathnames "content/" build-dir)))
         (static (clean-directory (merge-pathnames "static/" build-dir)))
         (data (clean-directory (merge-pathnames "data/" build-dir)))
         (public (merge-pathnames "public/" root))
         (published (make-hash-table :test 'equal))
         (shas '()))
    (clean-directory (merge-pathnames "wiki/" build-dir))
    (ensure-directories-exist src-root)
    ;; Every source first: an API child needs all of them on its
    ;; registry, and a page may link to another repository's page.
    (dolist (repo (site-repos site))
      (push (list repo (fetch-source repo (repo-src-dir src-root repo)
                                     :cache cache))
            shas))
    (setf shas (nreverse shas))
    (loop for (repo sha) in shas
          do (place-pages site repo sha (repo-src-dir src-root repo)
                          content static :published published))
    (loop for (repo sha) in shas
          for changelog = (repo-changelog repo)
          when changelog
            do (write-content-file
                content (format nil "news/releases/~A.md" (repo-name repo))
                (release-notes
                 (uiop:read-file-string
                  (merge-pathnames changelog (repo-src-dir src-root repo))
                  :external-format :utf-8)
                 (repo-name repo) sha
                 (make-resolver site repo sha changelog published)
                 :source changelog)))
    ;; Weights 100 apart in manifest order keep each library's packages
    ;; together in the API index and the sidebar (#5).
    (loop for (repo) in shas
          for index from 0
          when (repo-api repo)
            do (generate-api repo src-root (merge-pathnames "api/" content)
                             :first-weight (1+ (* 100 index))))
    (write-build-info (merge-pathnames "build-info.sexp" build-dir) shas)
    (write-build-json (merge-pathnames "build.json" data) shas)
    (clean-directory public)
    (run-hugo root public)
    (highlight-site public)
    (let ((problems (check-site public site
                                :words (and words (load-words words))
                                :strict strict)))
      ;; Hugo exits 0 with only a warning when it finds no layouts.
      (unless (probe-file (merge-pathnames "index.html" public))
        (push "public/: Hugo wrote no index.html; are layouts missing?"
              problems))
      (unless words
        (if strict
            (push "VGSITE_WORDS: no word list, so the word check did not run"
                  problems)
            (format *error-output* "~&warning: VGSITE_WORDS is not set; ~
                                    the word check was skipped.~%")))
      (setf problems
            (nconc problems
                   (loop for repo in (site-repos site)
                         when (repo-wiki repo)
                           append (build-wiki-home
                                   root site repo public
                                   (repo-src-dir src-root repo)))))
      (dolist (problem problems)
        (format *error-output* "~&~A~%" problem))
      problems)))
