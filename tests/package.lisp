;;;; The vgsite test package and suite.

(defpackage #:vgsite-tests
  (:use #:cl #:fiveam #:vgsite))

(in-package #:vgsite-tests)

(def-suite vgsite-tests :description "All vgsite tests.")

(defun write-temp-file (text &key (type "sexp"))
  "Write TEXT to a fresh temporary file of TYPE; return its pathname.
The caller deletes it."
  (let ((path (uiop:with-temporary-file (:pathname p :type type
                                         :keep t)
                p)))
    (with-open-file (s path :direction :output :if-exists :supersede
                            :external-format :utf-8)
      (write-string text s))
    path))

(defmacro with-temp-file ((var text &key (type "sexp")) &body body)
  "Bind VAR to a temporary file holding TEXT for BODY, then delete it."
  `(let ((,var (write-temp-file ,text :type ,type)))
     (unwind-protect (progn ,@body)
       (uiop:delete-file-if-exists ,var))))

(defun make-temp-dir ()
  "Create and return a fresh, empty temporary directory pathname.
The caller deletes the directory tree."
  (let ((probe (uiop:with-temporary-file (:pathname p :keep nil)
                 p)))
    (let ((dir (uiop:ensure-directory-pathname
                (format nil "~A-dir" (uiop:native-namestring probe)))))
      (ensure-directories-exist dir)
      dir)))

(defmacro with-temp-dir ((var) &body body)
  "Bind VAR to a fresh temporary directory for BODY, then delete it.
Files opened inside VAR must be closed before BODY returns."
  `(let ((,var (make-temp-dir)))
     (unwind-protect (progn ,@body)
       (uiop:delete-directory-tree ,var :validate t
                                        :if-does-not-exist :ignore))))
