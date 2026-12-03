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
