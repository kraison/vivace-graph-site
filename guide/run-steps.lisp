;;;; Standalone SBCL step runner for the Try it guide: prints each
;;;; step's marker and its last form's values, addresses dropped
;;;; (written-pages plan, Task 2; the check is scripts/check-guide.sh).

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
      (write-line (drop-addresses (prin1-to-string v))))))

(defun drop-addresses (text)
  "TEXT without the \" {1004A2B3C3}\" addresses SBCL prints in #<...>,
which differ on every run."
  (with-output-to-string (out)
    (loop with i = 0
          for start = (search " {" text :start2 i)
          for end = (and start (position #\} text :start start))
          while (and start end
                     (> end (+ start 2))
                     (every (lambda (c) (digit-char-p c 16))
                            (subseq text (+ start 2) end)))
          do (write-string text out :start i :end start)
             (setf i (1+ end))
          finally (write-string text out :start i))))

(defun run-script (path)
  (let* ((text (uiop:read-file-string path))
         (markers (find-step-markers text))
         (pos 0)
         (eof (gensym "EOF"))
         (pkg (find-package "CL-USER"))
         ;; A step prints its last form's values, as a notebook cell
         ;; does; what forms write themselves passes straight through.
         (last '())
         (pending nil))
    (flet ((finish-step ()
             (when pending
               (print-values last pkg)
               (setf pending nil))))
    (handler-case
        (loop
          (multiple-value-bind (form next-pos)
              (let ((*package* pkg)
                    (*read-eval* nil))
                (read-from-string text nil eof :start pos))
            (when (eq form eof)
              (finish-step)
              (return))
            (loop while (and markers (< (caar markers) next-pos))
                  do (finish-step)
                     (format t "~&;;; step: ~A~%" (cdr (pop markers))))
            (setf last (let ((*package* pkg))
                         (multiple-value-prog1
                             (multiple-value-list (eval form))
                           (setf pkg *package*)))
                  pending t)
            (setf pos next-pos)))
      (error (c)
        (format t "~&;;; error: ~A~%"
                (substitute #\Space #\Newline (princ-to-string c)))
        (finish-output)
        (uiop:quit 1))))
    (finish-output)
    (uiop:quit 0)))

(let ((args (uiop:command-line-arguments)))
  (unless (= (length args) 1)
    (format *error-output* "Usage: run-steps.lisp SCRIPT~%")
    (uiop:quit 2))
  (run-script (first args)))
