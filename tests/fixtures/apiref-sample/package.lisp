;;;; apiref-sample: the symbols the API reference test inspects.
;;;; Seven exports: six documented, one not.

(defpackage #:apiref-sample
  (:use #:cl)
  (:export #:documented-function
           #:undocumented-function
           #:documented-macro
           #:documented-generic
           #:documented-class
           #:*documented-variable*
           #:metacharacters))

(in-package #:apiref-sample)

(defclass base-class ()
  ())

(defclass documented-class (base-class)
  ()
  (:documentation "A documented class with one direct superclass."))

(defun documented-function (x &key y)
  "A documented function with a key argument."
  (list x y))

(defun undocumented-function (x)
  x)

(defmacro documented-macro (form)
  "A documented macro."
  `(progn ,form))

(defgeneric documented-generic (thing)
  (:documentation "A documented generic function."))

(defmethod documented-generic ((thing t))
  thing)

(defvar *documented-variable* 42
  "A documented special variable.")

(defun metacharacters ()
  "Use *x* and <y> & #z."
  nil)
