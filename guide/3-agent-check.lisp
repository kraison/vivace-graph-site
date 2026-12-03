;;;; Try it, part 3's check: start the memory server with the settings
;;;; on the page (guide/3-agent.sh, region "add") and make the tool calls
;;;; the page's conversation asks for.  Run by scripts/check-guide.sh as
;;;; sbcl --script; exits 1 at the first call that does not do what the
;;;; page says.

(require :asdf)
(load (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname)))
(ql:quickload (list :cl-mcp/client :cl-llm :cl-ppcre) :silent t)

(defpackage :try-agent-check (:use :cl))
(in-package :try-agent-check)

(defvar *here* (uiop:pathname-directory-pathname *load-truename*))

(defun add-region ()
  "The \"add\" region of 3-agent.sh as one line, continuations joined."
  (let ((lines (uiop:read-file-lines (merge-pathnames "3-agent.sh" *here*)))
        (in nil) (out '()))
    (dolist (line lines)
      (cond ((uiop:string-prefix-p "# step: " line)
             (setf in (string= (string-trim " " (subseq line 8)) "add")))
            (in (push (string-right-trim "\\ " line) out))))
    (format nil "~{~A~^ ~}" (nreverse out))))

(defun server-settings ()
  "The NAME=VALUE pairs and the script path from the add region."
  (let* ((words (remove "" (uiop:split-string (add-region) :separator " ")
                        :test #'string=))
         (env (remove-if-not (lambda (w) (cl-ppcre:scan "^[A-Z_]+=" w))
                             words))
         (script (car (last words))))
    (values env
            (if (uiop:string-prefix-p "~/" script)
                (namestring (merge-pathnames (subseq script 2)
                                             (user-homedir-pathname)))
                script))))

(defun fail (control &rest args)
  (format t "~&;;; error: ~?~%" control args)
  (finish-output)
  (uiop:quit 1))

(defun call (client tool &rest args)
  "Call TOOL with ARGS, a plist of string keys and values; return the
parsed result and its JSON text, or fail if the server refused."
  (let* ((alist (loop for (k v) on args by #'cddr collect (cons k v)))
         (out (cl-mcp.client:call-tool client tool alist))
         (text (cdr (assoc "text" (first (getf out :content))
                           :test #'string=))))
    (when (getf out :is-error)
      (fail "~A refused: ~A" tool text))
    (values (cl-llm.json:parse text) text)))

(defun get* (object &rest keys)
  (reduce (lambda (o k) (cl-llm.json:jget o k)) keys :initial-value object))

(defun check (what ok)
  (format t "~&~:[FAIL~;ok~]   ~A~%" ok what)
  (unless ok (fail "~A" what)))

(multiple-value-bind (env script) (server-settings)
  (let ((store (cdr (assoc "CL_LLM_MEMORY_STORE"
                           (mapcar (lambda (e)
                                     (let ((at (position #\= e)))
                                       (cons (subseq e 0 at)
                                             (subseq e (1+ at)))))
                                   env)
                           :test #'string=))))
    ;; The page's folder, fresh: the check starts from nothing.
    (uiop:delete-directory-tree
     (uiop:ensure-directory-pathname "/tmp/vivace-try/memory/")
     :validate t :if-does-not-exist :ignore)
    (dolist (e env)
      (let ((at (position #\= e)))
        (setf (uiop:getenv (subseq e 0 at)) (subseq e (1+ at)))))
    (let ((client (cl-mcp.client:make-client :command (list script))))
      (cl-mcp.client:connect client)
      (unwind-protect
           (let ((tools (mapcar (lambda (tool) (getf tool :name))
                                (cl-mcp.client:list-tools client))))
             (check "the server has conclude, recall, conclude-absence, query"
                    (every (lambda (name)
                             (member name tools :test #'string=))
                           '("conclude" "recall" "conclude-absence" "query")))
             ;; "Remember that pump-7 has stood in field-3 since 10 January."
             (call client "conclude"
                   "subject-namespace" "pump" "subject-key" "pump-7"
                   "relation" "located-in"
                   "object-namespace" "field" "object-key" "field-3"
                   "rule" "user-says" "standing" "asserted"
                   "valid-from" "2026-01-10T00:00:00Z")
             ;; "Pump-7 was moved to the depot on 15 March."
             (call client "conclude"
                   "subject-namespace" "pump" "subject-key" "pump-7"
                   "relation" "located-in"
                   "object-namespace" "place" "object-key" "depot"
                   "rule" "user-says" "standing" "asserted"
                   "valid-from" "2026-03-15T00:00:00Z")
             (let ((records (get* (call client "recall"
                                        "subject-namespace" "pump"
                                        "subject-key" "pump-7")
                                  "records")))
               (check "both beliefs are kept, the old one superseded"
                      (and (= 2 (length records))
                           (some (lambda (r)
                                   (and (not (get* r "current"))
                                        (get* r "superseded-by")))
                                 records))))
             ;; "Where was pump-7 on 1 February?"
             (multiple-value-bind (then text)
                 (call client "recall"
                       "subject-namespace" "pump" "subject-key" "pump-7"
                       "at" "2026-02-01T00:00:00Z")
               (check "on 1 February it was in field-3"
                      (and (= 1 (length (get* then "records")))
                           (search "\"field-3\"" text)
                           (not (search "\"depot\"" text)))))
             ;; "Has anyone recorded pump-7's last inspection?  If not,
             ;; record that you looked."
             (let ((none (get* (call client "recall"
                                     "subject-namespace" "pump"
                                     "subject-key" "pump-7"
                                     "relation" "inspected-on")
                               "records")))
               (check "no inspection is recorded" (zerop (length none))))
             (let ((absence (call client "conclude-absence"
                                  "subject-namespace" "pump"
                                  "subject-key" "pump-7"
                                  "relation" "inspected-on"
                                  "rule" "searched-memory"
                                  "standing" "searched-empty")))
               (check "the absence is recorded"
                      (string= "concluded" (get* absence "outcome"))))
             ;; "List, with a Prolog query, everywhere pump-7 has been."
             (multiple-value-bind (rows text)
                 (call client "query"
                       "text" (concatenate
                               'string
                               "(is-a ?c belief-binary) "
                               "(node-slot-value ?c subject-key \"pump-7\") "
                               "(node-slot-value ?c object-key ?where)"))
               (declare (ignore rows))
               (check "the query lists field-3 and the depot"
                      (and (search "\"field-3\"" text)
                           (search "\"depot\"" text))))
             ;; So the clean-close check below reads the right path.
             (check "the store is marked open while the server runs"
                    (probe-file (merge-pathnames ".dirty" store))))
        ;; EOF to the server, which closes its store and exits; a
        ;; minute's grace, then cl-mcp stops it (leaving .dirty).
        (cl-mcp.client:disconnect client :timeout 60))
      (check "the store is closed cleanly"
             (not (probe-file (merge-pathnames ".dirty" store)))))))

(format t "~&;;; part 3 matched~%")
(uiop:quit 0)
