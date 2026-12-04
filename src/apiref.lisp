;;;; The API reference: the parent half, which runs a child SBCL.
;;;; The child is scripts/apiref.lisp; format: Task 6 of the plan.

(in-package #:vgsite)

(define-condition apiref-error (error)
  ((message :initarg :message :reader apiref-error-message))
  (:report (lambda (c s) (write-string (apiref-error-message c) s))))

(defun escape-markdown (string)
  "Return STRING escaped for use as Markdown body text.
It backslash-escapes \\, `, *, _, [ and ]; writes &, < and > as HTML
entities; and escapes # only when it starts a line.  The trap: it is
for body text, not for a heading or a URL, and it is not idempotent."
  (with-output-to-string (out)
    (let ((line-start t))
      (loop for char across string
            do (case char
                 (#\\ (write-string "\\\\" out))
                 (#\` (write-string "\\`" out))
                 (#\* (write-string "\\*" out))
                 (#\_ (write-string "\\_" out))
                 (#\[ (write-string "\\[" out))
                 (#\] (write-string "\\]" out))
                 (#\& (write-string "&amp;" out))
                 (#\< (write-string "&lt;" out))
                 (#\> (write-string "&gt;" out))
                 (#\# (if line-start
                          (write-string "\\#" out)
                          (write-char char out)))
                 (#\Newline
                  (write-char char out)
                  (setf line-start t))
                 (t (write-char char out)))
               (unless (char= char #\Newline)
                 (setf line-start nil))))))

(defun last-lines (text count)
  "Return the last COUNT lines of TEXT, each followed by a newline.
The trap: a trailing newline yields an empty final line, so trim the
result before showing it."
  (let ((lines '())
        (start 0))
    (loop for end = (position #\Newline text :start start)
          while end
          do (push (subseq text start end) lines)
             (setf start (1+ end)))
    (push (subseq text start) lines)
    (format nil "~{~A~%~}" (last (nreverse lines) count))))

(defun run-child (command log)
  "Run COMMAND, sending its output and errors to the file LOG.
Return true when it exits zero and NIL when it does not.  The trap:
LOG is overwritten, not appended to."
  (handler-case
      (progn
        (uiop:run-program command
                          :output log
                          :error-output :output
                          :external-format :utf-8)
        t)
    (uiop:subprocess-error () nil)))

(defun generate-api (repo src-root out-dir &key (first-weight 1))
  "Write REPO's API reference pages into OUT-DIR and return their paths.
It runs a child SBCL, with SRC-ROOT first in ASDF's source registry, to
load REPO's systems and write one Markdown page per package, weighted
from FIRST-WEIGHT and named for REPO's library.  The trap: the child is
a fresh image, so every system must be findable under SRC-ROOT or
through Quicklisp."
  (let* ((api (repo-api repo))
         (systems (mapcar #'string (getf api :systems)))
         (packages (mapcar #'string (getf api :packages)))
         (registry-root (uiop:ensure-directory-pathname src-root))
         (out (uiop:ensure-directory-pathname out-dir))
         (script (asdf:system-relative-pathname
                  "vgsite" "scripts/apiref.lisp")))
    (ensure-directories-exist out)
    (let ((log (uiop:with-temporary-file (:pathname path
                                          :type "log" :keep t)
                 path)))
      (unwind-protect
           (progn
             (unless (run-child
                      (list "sbcl" "--dynamic-space-size" "4096"
                            "--non-interactive"
                            "--load" (uiop:native-namestring script)
                            "--eval"
                            (format nil
                                    "(vgsite-apiref:main ~S ~S '~S '~S ~D ~S)"
                                    (uiop:native-namestring registry-root)
                                    (uiop:native-namestring out)
                                    systems packages first-weight
                                    (repo-name repo)))
                      log)
               (error 'apiref-error
                      :message
                      (format nil
                              "the API reference child failed:~%~A"
                              (last-lines
                               (uiop:read-file-string log) 20))))
             (mapcar (lambda (package)
                       (merge-pathnames
                        (format nil "~A.md" (string-downcase package))
                        out))
                     packages))
        (uiop:delete-file-if-exists log)))))
