;;;; The manifest: which repositories, at which refs, publish what.
;;;; Format: docs/superpowers/plans/2026-12-03-site-build.md, Task 1.

(in-package #:vgsite)

(define-condition manifest-error (error)
  ((message :initarg :message :reader manifest-error-message))
  (:report (lambda (c s) (write-string (manifest-error-message c) s))))

(defun manifest-fail (control &rest args)
  (error 'manifest-error :message (apply #'format nil control args)))

(defstruct site
  (base-url nil :type string)
  (public-repos '() :type list)
  (repos '() :type list))

(defstruct repo
  (name nil :type string)
  (url nil :type string)
  (ref nil :type string)
  (pages '() :type list)
  (assets '() :type list)
  (changelog nil)
  (wiki nil)
  (api nil))

(defstruct page-spec
  (source nil :type string)
  (section nil :type string)
  slug title weight split)

(defun check-keys (plist allowed where)
  "Signal MANIFEST-ERROR unless PLIST is a property list whose keys are
all in ALLOWED.  WHERE names the form in the message."
  (unless (and (listp plist) (evenp (length plist)))
    (manifest-fail "~A is not a property list: ~S" where plist))
  (loop for key in plist by #'cddr
        unless (member key allowed)
          do (manifest-fail "~A: unknown key ~S" where key)))

(defun required-string (plist key where)
  (let ((value (getf plist key)))
    (unless (and (stringp value) (plusp (length value)))
      (manifest-fail "~A: ~S must be a non-empty string" where key))
    value))

(defun wiki-template (plist where)
  "PLIST's :wiki, a relative path with no .. segment, or NIL if absent.
Its file is pushed to a public wiki, so it must come from the site."
  (when (loop for key in plist by #'cddr thereis (eq key :wiki))
    (let ((path (required-string plist :wiki where)))
      (when (or (char= #\/ (char path 0))
                (member ".." (uiop:split-string path :separator "/")
                        :test #'string=))
        (manifest-fail "~A: :wiki must be a path inside the site, not ~S"
                       where path))
      path)))

(defun glob-p (source)
  "True when SOURCE holds a wildcard that page placement expands: * or
{a,b} (see WILDCARD-SEGMENT-P in content.lisp)."
  (or (find #\* source)
      (and (find #\{ source) (find #\} source))))

(defun parse-page (form repo-name)
  (unless (and (consp form) (stringp (first form)))
    (manifest-fail "repo ~A: a page is (SOURCE &key ...), not ~S"
                   repo-name form))
  (let* ((source (first form))
         (options (rest form))
         (where (format nil "repo ~A, page ~A" repo-name source)))
    (check-keys options '(:section :slug :title :weight :split) where)
    (make-page-spec
     :source source
     :section (required-string options :section where)
     :slug (or (getf options :slug)
               (unless (glob-p source)
                 (pathname-name (uiop:parse-unix-namestring source))))
     :title (getf options :title)
     :weight (getf options :weight)
     :split (getf options :split))))

(defun parse-repo (form)
  (check-keys form '(:name :url :ref :pages :assets :changelog :wiki :api)
              "a repo")
  (let* ((name (required-string form :name "a repo"))
         (where (format nil "repo ~A" name)))
    (make-repo
     :name name
     :url (required-string form :url where)
     :ref (required-string form :ref where)
     :pages (mapcar (lambda (page) (parse-page page name))
                    (getf form :pages))
     :assets (getf form :assets)
     :changelog (getf form :changelog)
     :wiki (wiki-template form where)
     :api (getf form :api))))

(defun read-manifest (pathname)
  "Read the manifest at PATHNAME and return a SITE.  Signals
MANIFEST-ERROR for a malformed file, a missing key or a duplicate repo.
The file is read with *READ-EVAL* off: #. never runs."
  (let ((form (handler-case
                  (with-open-file (s pathname :external-format :utf-8)
                    (with-standard-io-syntax
                      (let ((*read-eval* nil)
                            (*package* (find-package :keyword)))
                        (read s))))
                (manifest-error (e) (error e))
                (error (e)
                  (manifest-fail "~A: cannot read the manifest: ~A"
                                 pathname e)))))
    (check-keys form '(:base-url :public-repos :repos) "the manifest")
    (let* ((base-url (required-string form :base-url "the manifest"))
           (repos (mapcar #'parse-repo (getf form :repos))))
      (unless (char= #\/ (char base-url (1- (length base-url))))
        (manifest-fail "the manifest: :base-url must end with /"))
      (loop for (repo . rest) on repos
            when (find (repo-name repo) rest
                       :key #'repo-name :test #'string=)
              do (manifest-fail "repo ~A appears twice" (repo-name repo)))
      (make-site :base-url base-url
                 :public-repos (getf form :public-repos)
                 :repos repos))))

(defun find-repo (site name)
  "The repo named NAME in SITE, or NIL."
  (find name (site-repos site) :key #'repo-name :test #'string=))
