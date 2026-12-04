;;;; The API reference child: loads a repository's systems in a fresh
;;;; SBCL and writes one Markdown page per package.
;;;; The parent is src/apiref.lisp; format: Task 6 of the plan.

(require :asdf)
(require :sb-introspect)

(defpackage #:vgsite-apiref
  (:use #:cl)
  (:export #:main))

(in-package #:vgsite-apiref)

;;; The child reuses the parent's escaping, so both halves agree.  The
;;; parent file sits beside this script, not in the registry: the
;;; registry belongs to the repository being documented.

(defun vgsite-root ()
  "Return the checkout directory that holds this script and src/.
The trap: it needs *LOAD-TRUENAME*, so it must run while this file
is being loaded."
  (uiop:pathname-parent-directory-pathname
   (uiop:pathname-directory-pathname
    (or *load-truename* *load-pathname*
        (error "Cannot find scripts/apiref.lisp.")))))

(let ((root (vgsite-root)))
  (load (merge-pathnames "src/package.lisp" root))
  (load (merge-pathnames "src/apiref.lisp" root)))

(defun package-designator (name)
  "Return the package named NAME, tolerating either case, or NIL.
The trap: it must run after the systems that define the package are
loaded."
  (or (find-package (string-upcase name))
      (find-package name)))

(defun symbol-kind (symbol)
  "Return :MACRO, :GENERIC, :FUNCTION, :CLASS, :VARIABLE or :UNKNOWN.
The trap: a symbol that is both fbound and bound is reported by its
function first."
  (cond ((macro-function symbol) :macro)
        ((and (fboundp symbol)
              (typep (fdefinition symbol) 'sb-mop:generic-function))
         :generic)
        ((fboundp symbol) :function)
        ((find-class symbol nil) :class)
        ((boundp symbol) :variable)
        (t :unknown)))

(defun kind-name (kind)
  "Return the human-readable name of KIND.
The trap: an unrecognized KIND is reported as unknown."
  (case kind
    (:macro "macro")
    (:generic "generic function")
    (:function "function")
    (:class "class")
    (:variable "variable")
    (t "unknown")))

(defun lambda-list-text (symbol kind)
  "Return SYMBOL's call form, (name . lambda-list), as a lower-case
string, or NIL.  The trap: SBCL's introspection can fail or find no
list, which is NIL, not an error."
  (handler-case
      (let ((*package* (or (symbol-package symbol) *package*))
            (*print-case* :downcase)
            (lambda-list
              (case kind
                (:macro (sb-introspect:function-lambda-list
                         (macro-function symbol)))
                (:generic (sb-mop:generic-function-lambda-list
                           (fdefinition symbol)))
                (:function (sb-introspect:function-lambda-list symbol))
                (t :none))))
        (unless (eq lambda-list :none)
          (format nil "(~S~{ ~S~})" symbol lambda-list)))
    (error () nil)))

(defun class-text (symbol)
  "Return SYMBOL's class as a lower-case DEFCLASS form naming its
superclasses, or NIL when SYMBOL does not name a class.  The trap: the
superclass symbols print with whatever package they live in."
  (let ((class (find-class symbol nil)))
    (when class
      (let ((*package* (or (symbol-package symbol) *package*))
            (*print-case* :downcase))
        (format nil "(defclass ~S (~{~S~^ ~}))"
                (sb-mop:class-name class)
                (mapcar #'sb-mop:class-name
                        (sb-mop:class-direct-superclasses class)))))))

(defun symbol-documentation (symbol kind)
  "Return SYMBOL's documentation for KIND, or NIL.
The trap: SBCL stores a class's docstring as type documentation."
  (handler-case
      (case kind
        (:class (or (documentation symbol 'type)
                    (documentation (find-class symbol nil) t)))
        (:variable (documentation symbol 'variable))
        (t (documentation symbol 'function)))
    (error () nil)))

(defun entry (symbol)
  "Return SYMBOL's kind, documentation and argument text.
The trap: an undocumented symbol's documentation is NIL."
  (let* ((kind (symbol-kind symbol))
         (doc (symbol-documentation symbol kind))
         (body (if (eq kind :class)
                   (class-text symbol)
                   (lambda-list-text symbol kind))))
    (list kind doc body)))

(defun documented-p (doc)
  "Return true when DOC is a non-empty string, NIL otherwise.
The trap: NIL and the empty string both mean undocumented."
  (and (stringp doc) (plusp (length doc))))

(defun write-package-page (package name weight library out-dir)
  "Write PACKAGE's API page to OUT-DIR as NAME.md, titled NAME in lower
case and naming LIBRARY, and return NIL.  The trap: it overwrites a page
of the same name without warning."
  (let* ((symbols (let ((result '()))
                    (do-external-symbols (symbol package)
                      (push symbol result))
                    (sort result #'string< :key #'symbol-name)))
         (entries (mapcar #'entry symbols))
         (documented (count-if
                      (lambda (e) (documented-p (second e)))
                      entries))
         (path (merge-pathnames
                (format nil "~A.md" (string-downcase name))
                out-dir)))
    (with-open-file (out path :direction :output
                              :if-exists :supersede
                              :if-does-not-exist :create
                              :external-format :utf-8)
      (format out "---~%title: \"~(~A~)\"~%weight: ~D~%~
                   ~@[library: \"~A\"~%~]---~%~%"
              name weight library)
      (format out "~D of ~D exported symbols have a docstring.~%"
              documented (length entries))
      (loop for symbol in symbols
            for (kind doc body) in entries
            ;; Code font: a name like *GRAPH* would otherwise render
            ;; as emphasis.
            do (format out "~%### `~(~A~)`~%~%~A~%~%```lisp~%~A~%```~%"
                       (symbol-name symbol) (kind-name kind)
                       (or body "(no lambda list)"))
               (when (documented-p doc)
                 (format out "~%~A~%"
                         (vgsite:escape-markdown doc)))))))

(defun main (registry-root out-dir systems packages
             &optional (first-weight 1) library)
  "Write a page per package in PACKAGES to OUT-DIR, weighted from
FIRST-WEIGHT and naming LIBRARY, and return NIL.  SYSTEMS are
quickloaded after REGISTRY-ROOT is made the first ASDF source registry.
The trap: this is the child image, and it exits non-zero on a system or
package it cannot find."
  (asdf:initialize-source-registry
   `(:source-registry (:tree ,registry-root)
     :inherit-configuration))
  (dolist (system systems)
    (ql:quickload system :silent t))
  (let ((out (uiop:ensure-directory-pathname out-dir)))
    (ensure-directories-exist out)
    (loop for name in packages
          for weight from first-weight
          for package = (package-designator name)
          do (unless package
               (error "No package named ~A after loading ~A."
                      name systems))
             (write-package-page package name weight library out))))
