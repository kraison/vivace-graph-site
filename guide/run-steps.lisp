;;;; Standalone SBCL step runner for the Try it guide.

(require :asdf)

(let ((ql (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname))))
  (when (probe-file ql)
    (load ql :verbose nil :print nil)))

(defun trim-line (s)
  (string-trim '(#\Space #\Tab #\Return) s))

(defun find-step-markers (text)
  "Return an alist of (char-pos . name) for every ;;; step: NAME line."
  (let ((prefix ";;; step: ")
        (len (length text))
        (pos 0)
        (markers '()))
    (loop for nl = (and (< pos len) (position #\Newline text :start pos))
          for end = (or nl len)
          while (< pos len)
          do (when (and (>= (- end pos) (length prefix))
                        (string= text prefix :start1 pos
                                 :end1 (+ pos (length prefix))))
               (push (cons pos
                           (trim-line
                            (subseq text (+ pos (length prefix)) end)))
                     markers))
             (setf pos (1+ end)))
    (nreverse markers)))

(defun print-values (values pkg)
  (let ((*package* pkg)
        (*print-case* :downcase)
        (*print-pretty* nil)
        (*print-right-margin* 80)
        (*print-readably* nil))
    (dolist (v values)
      (prin1 v)
      (terpri))))

(defun run-script (path)
  (let* ((text (uiop:read-file-string path))
         (markers (find-step-markers text))
         (pos 0)
         (eof (gensym "EOF"))
         (pkg (find-package "CL-USER")))
    (handler-case
        (loop
          (multiple-value-bind (form next-pos)
              (let ((*package* pkg)
                    (*read-eval* nil))
                (read-from-string text nil eof :start pos))
            (when (eq form eof)
              (return))
            (loop while (and markers (< (caar markers) next-pos))
                  do (format t "~&;;; step: ~A~%" (cdr (pop markers))))
            (let ((vals (let ((*package* pkg))
                          (multiple-value-prog1
                              (multiple-value-list (eval form))
                            (setf pkg *package*)))))
              (print-values vals pkg))
            (setf pos next-pos)))
      (error (c)
        (format t "~&;;; error: ~A~%"
                (substitute #\Space #\Newline (princ-to-string c)))
        (finish-output)
        (uiop:quit 1)))
    (finish-output)
    (uiop:quit 0)))

(let ((args (uiop:command-line-arguments)))
  (unless (= (length args) 1)
    (format *error-output* "Usage: run-steps.lisp SCRIPT~%")
    (uiop:quit 2))
  (run-script (first args)))
