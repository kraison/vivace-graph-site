;;;; The guide's step runner (written-pages plan, Task 2).

(in-package #:vgsite-tests)

(def-suite guide-tests :in vgsite-tests)
(in-suite guide-tests)

(defun guide-runner-path ()
  (uiop:native-namestring
   (asdf:system-relative-pathname :vgsite "guide/run-steps.lisp")))

(defun run-guide-script (script-text)
  "Run SCRIPT-TEXT with guide/run-steps.lisp under an empty HOME.
Returns (values output exit-status)."
  (with-temp-file (script script-text :type "lisp")
    (with-temp-dir (home)
      (multiple-value-bind (output error-output status)
          (uiop:run-program
           (list "sbcl" "--script" (guide-runner-path)
                 (uiop:native-namestring script))
           :output :string
           :error-output :string
           :ignore-error-status t
           :environment (list (format nil "HOME=~A"
                                      (uiop:native-namestring home))
                              (format nil "PATH=~A"
                                      (or (uiop:getenv "PATH") ""))))
        (declare (ignore error-output))
        (values output status)))))

(test run-steps-prints-the-last-values
  ;; A step shows its last form's values, as a notebook cell does.
  (multiple-value-bind (out status)
      (run-guide-script
       (format nil ";;; step: one~%(+ 1 2)~%(values :a \"b\")~%"))
    (is (= 0 status))
    (is (string= (format nil ";;; step: one~%:a~%\"b\"~%") out))))

(test run-steps-marks-each-step
  (multiple-value-bind (out status)
      (run-guide-script
       (format nil ";;; step: one~%1~%;;; step: two~%2~%"))
    (is (= 0 status))
    (is (string= (format nil ";;; step: one~%1~%;;; step: two~%2~%") out))))

(test run-steps-passes-output-through
  (multiple-value-bind (out status)
      (run-guide-script "(format t \"hi~%\")")
    (is (= 0 status))
    (is (string= (format nil "hi~%nil~%") out))))

(test run-steps-lowercases-symbols
  (multiple-value-bind (out status)
      (run-guide-script "(list 'foo :bar)")
    (is (= 0 status))
    (is (string= (format nil "(foo :bar)~%") out))))

(test run-steps-follows-in-package
  (multiple-value-bind (out status)
      (run-guide-script
       (format nil "(defpackage :rs-demo (:use :cl))~%~
                    (in-package :rs-demo)~%'x~%"))
    (is (= 0 status))
    (let ((lines (uiop:split-string (string-right-trim '(#\Newline) out)
                                    :separator '(#\Newline))))
      (is (string= "x" (car (last lines)))))))

(test run-steps-stops-on-error
  (multiple-value-bind (out status)
      (run-guide-script "(error \"boom\")")
    (is (= 1 status))
    (is (uiop:string-prefix-p ";;; error: " out))
    (is (search "boom" out))))

(test run-steps-drops-addresses
  ;; An object's address differs on every run; the page cannot show it.
  (multiple-value-bind (out status)
      (run-guide-script
       (format nil "(defclass rs-thing () ())~%(make-instance 'rs-thing)~%"))
    (is (= 0 status))
    (is (search (format nil "#<rs-thing>~%") out))))
