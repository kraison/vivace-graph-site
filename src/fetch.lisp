;;;; Fetching a repository at a ref into a working tree.
;;;; Plan: docs/superpowers/plans/2026-12-03-site-build.md, Task 2.

(in-package #:vgsite)

(define-condition fetch-error (error)
  ((message :initarg :message :reader fetch-error-message))
  (:report (lambda (c s) (write-string (fetch-error-message c) s))))

(defun fetch-fail (control &rest args)
  "Signal FETCH-ERROR formatted with CONTROL and ARGS.  Never returns.
Callers must pass literal or trusted format controls."
  (error 'fetch-error :message (apply #'format nil control args)))

(defun cache-dir ()
  "Return the directory pathname for cached repository mirrors:
$VGSITE_CACHE when set and non-empty, or ~/.cache/vgsite/repos/.
Does not create the directory on disk."
  (let ((env (uiop:getenvp "VGSITE_CACHE")))
    (if env
        (uiop:ensure-directory-pathname env)
        (merge-pathnames ".cache/vgsite/repos/" (user-homedir-pathname)))))

(defun run-git (args &key where)
  "Run git with argument list ARGS and return trimmed stdout.  Signals
FETCH-ERROR naming WHERE if git exits non-zero."
  (multiple-value-bind (out err code)
      (uiop:run-program (cons "git" args)
                        :output :string
                        :error-output :string
                        :ignore-error-status t)
    (unless (zerop code)
      (fetch-fail "~A: git failed (exit ~D): ~A"
                  where code
                  (string-trim '(#\Space #\Newline #\Return) err)))
    (string-trim '(#\Space #\Newline #\Return) out)))

(defun ensure-mirror (repo cache)
  "Ensure a bare mirror of REPO exists at CACHE/<name>.git, cloning on
first use or fetching updates otherwise.  Returns the mirror directory
pathname.  Signals FETCH-ERROR if git fails."
  (let* ((cache-dir (uiop:ensure-directory-pathname cache))
         (mirror (uiop:ensure-directory-pathname
                  (merge-pathnames (format nil "~A.git" (repo-name repo))
                                   cache-dir)))
         (mirror-str (uiop:native-namestring mirror))
         (where (format nil "repo ~A" (repo-name repo))))
    (ensure-directories-exist cache-dir)
    (if (uiop:directory-exists-p mirror)
        (run-git (list "-C" mirror-str "fetch" "--prune" "origin")
                 :where where)
        (run-git (list "clone" "--mirror" "--" (repo-url repo) mirror-str)
                 :where where))
    mirror))

(defun resolve-commit (mirror repo)
  "Resolve REPO's ref in MIRROR to a 40-character commit SHA string.
Signals FETCH-ERROR naming the ref when it cannot be resolved as a
commit, including refs that start with a dash."
  (let* ((ref (repo-ref repo))
         (spec (format nil "~A^{commit}" ref)))
    (when (or (zerop (length ref)) (char= #\- (char ref 0)))
      (fetch-fail "repo ~A: unknown ref ~A" (repo-name repo) ref))
    (multiple-value-bind (out err code)
        (uiop:run-program (list "git" "-C" (uiop:native-namestring mirror)
                                "rev-parse" "--verify" "--quiet"
                                spec "--")
                          :output :string
                          :error-output :string
                          :ignore-error-status t)
      (declare (ignore err))
      (let ((sha (string-trim '(#\Space #\Newline #\Return) out)))
        (unless (and (zerop code) (= 40 (length sha)))
          (fetch-fail "repo ~A: unknown ref ~A" (repo-name repo) ref))
        sha))))

(defun empty-directory (dir)
  "Ensure DIR exists as an empty directory, deleting any prior contents.
Signals an error if DIR is the root directory."
  (let ((target (uiop:ensure-directory-pathname dir)))
    (when (uiop:directory-exists-p target)
      (uiop:delete-directory-tree target :validate t))
    (ensure-directories-exist target)
    target))

(defun extract-commit (mirror sha dest repo)
  "Extract commit SHA from MIRROR into existing empty directory DEST via
git archive and tar.  Returns DEST.  Signals FETCH-ERROR if archiving or
extraction fails."
  (uiop:with-temporary-file (:pathname archive :type "tar")
    (let ((mirror-str (uiop:native-namestring mirror))
          (archive-str (uiop:native-namestring archive))
          (dest-str (uiop:native-namestring dest))
          (where (format nil "repo ~A (~A)" (repo-name repo) sha)))
      (run-git (list "-C" mirror-str "archive" "--format=tar"
                     "-o" archive-str sha)
               :where where)
      (multiple-value-bind (out err code)
          (uiop:run-program (list "tar" "-xf" archive-str "-C" dest-str)
                            :output :string
                            :error-output :string
                            :ignore-error-status t)
        (declare (ignore out))
        (unless (zerop code)
          (fetch-fail "~A: tar failed (exit ~D): ~A"
                      where code
                      (string-trim '(#\Space #\Newline #\Return) err))))))
  dest)

(defun fetch-source (repo dest-dir &key (cache (cache-dir)))
  "Mirror or update REPO under CACHE/<name>.git, resolve its ref to a
commit, and extract that tree into DEST-DIR, returning the 40-character
SHA string.  DEST-DIR is wiped before extraction, and an unknown ref
signals FETCH-ERROR naming the ref."
  (let* ((mirror (ensure-mirror repo cache))
         (sha (resolve-commit mirror repo))
         (dest (empty-directory dest-dir)))
    (extract-commit mirror sha dest repo)
    sha))
