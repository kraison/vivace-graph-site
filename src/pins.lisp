;;;; The guide's pins: the commits the manifest's refs resolve to
;;;; (written-pages plan, Task 1).

(in-package #:vgsite)

(define-condition pins-error (error)
  ((message :initarg :message :reader pins-error-message))
  (:report (lambda (c s) (write-string (pins-error-message c) s))))

(defun sha-40-p (ref)
  "True when REF is already a 40-hex-digit commit SHA."
  (and (stringp ref)
       (cl-ppcre:scan "^[0-9a-fA-F]{40}$" ref)
       t))

(defun parse-ls-remote (output)
  "Parse `git ls-remote` OUTPUT into an alist of (refname . sha)."
  (loop for line in (uiop:split-string output :separator '(#\Newline))
        for trimmed = (string-right-trim '(#\Return) line)
        when (plusp (length trimmed))
          append (cl-ppcre:register-groups-bind (sha refname)
                     ("^([0-9a-fA-F]{40})\\t(.+)$" trimmed)
                   (when (and sha refname)
                     (list (cons refname sha))))))

(defun resolve-repo-ref (repo)
  "Resolve REPO's ref to a 40-hex commit SHA via `git ls-remote`, or
return it unchanged if it is already 40 hex digits.  Signals
PINS-ERROR when the ref cannot be resolved."
  (let ((name (repo-name repo))
        (url (repo-url repo))
        (ref (repo-ref repo)))
    (when (sha-40-p ref)
      (return-from resolve-repo-ref ref))
    (multiple-value-bind (out err code)
        (uiop:run-program
         (list "git" "ls-remote" url
               (format nil "refs/heads/~A" ref)
               (format nil "refs/tags/~A*" ref))
         :output :string :error-output :string
         :ignore-error-status t)
      (unless (zerop code)
        (error 'pins-error
               :message (format nil "repo ~A (~A) ref ~A: git ls-remote ~
                                     exited ~D: ~A"
                                name url ref code err)))
      (let* ((refs (parse-ls-remote out))
             (candidates (list (format nil "refs/heads/~A" ref)
                               (format nil "refs/tags/~A^{}" ref)
                               (format nil "refs/tags/~A" ref)))
             (hit (loop for cand in candidates
                        for pair = (assoc cand refs :test #'string=)
                        when pair return (cdr pair))))
        (or hit
            (error 'pins-error
                   :message (format nil "repo ~A (~A): cannot resolve ref ~A"
                                    name url ref)))))))

(defun manifest-pins (site)
  "Return a list of (name url sha) for each repository in SITE, in
manifest order.  Signals PINS-ERROR if any ref cannot be resolved."
  (loop for repo in (site-repos site)
        collect (list (repo-name repo)
                      (repo-url repo)
                      (resolve-repo-ref repo))))

(defun write-pins (pins stream)
  "Write PINS, a list of (name url sha), to STREAM as one line per pin:
NAME URL SHA, single-space separated, newline-terminated."
  (dolist (pin pins)
    (destructuring-bind (name url sha) pin
      (format stream "~A ~A ~A~%" name url sha))))
