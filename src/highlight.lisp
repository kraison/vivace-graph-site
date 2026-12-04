;;;; Syntax highlighting for Lisp and Prolog code blocks in built HTML.

(in-package #:vgsite)

(defparameter *html-entity-scanner*
  (cl-ppcre:create-scanner
   "&(?:(lt|gt|amp|quot|apos)|#([0-9]+)|#[xX]([0-9a-fA-F]+));"))

(defparameter *number-token-scanner*
  (cl-ppcre:create-scanner
   (concatenate 'string
                "^[+-]?(?:[0-9]+/[0-9]+"
                "|(?:[0-9]+\\.[0-9]*|\\.[0-9]+|[0-9]+)"
                "(?:[eEsSfFdDlL][+-]?[0-9]+)?)$")))

(defparameter *org-block-scanner*
  (cl-ppcre:create-scanner
   (concatenate 'string
                "(?s)<div class=\"src src-([^\"]+)\">\\s*"
                "<div class=\"highlight\"><pre[^>]*><code[^>]*>"
                "(.*?)</code></pre></div>\\s*</div>")))

(defparameter *md-block-scanner*
  (cl-ppcre:create-scanner
   "(?s)<pre><code class=\"language-([^\"]+)\">(.*?)</code></pre>"))

(defparameter *html-tag-scanner*
  (cl-ppcre:create-scanner "<[^>]*>"))

(defparameter *highlighted-languages*
  '("lisp" "common-lisp" "prolog"))

(defun entity-string (code)
  "The character numeric entity CODE names, as a string; U+FFFD for NUL,
a surrogate or a code past Unicode, as a browser shows them."
  (string (code-char (if (or (zerop code) (<= #xD800 code #xDFFF)
                             (> code #x10FFFF))
                         #xFFFD
                         code))))

(defun decode-html-entities (text)
  "Decode standard and numeric HTML entities in TEXT in a single pass.
Unknown named entities are left unchanged."
  (cl-ppcre:regex-replace-all
   *html-entity-scanner*
   text
   (lambda (target start end match-start match-end reg-starts reg-ends)
     (declare (ignore start end match-start match-end))
     (flet ((group (i)
              (and (aref reg-starts i)
                   (subseq target (aref reg-starts i) (aref reg-ends i)))))
       (let ((named (group 0))
             (dec (group 1))
             (hex (group 2)))
         (cond
           (named
            (cond ((string= named "lt") "<")
                  ((string= named "gt") ">")
                  ((string= named "amp") "&")
                  ((string= named "quot") "\"")
                  ((string= named "apos") "'")))
           (dec (entity-string (parse-integer dec :radix 10)))
           (hex (entity-string (parse-integer hex :radix 16)))))))))

(defparameter *highlight-entity-scanner*
  (cl-ppcre:create-scanner
   (concatenate 'string
                "&(?:(lt|gt|amp|quot|apos)"
                "|#([0-9]+)|#[xX]([0-9a-fA-F]+)"
                "|([a-zA-Z][a-zA-Z0-9]*));")))

(defun decode-for-highlight (text)
  "Decode known HTML entities in TEXT, replacing unknown named entities
with #\\Nul and returning (values decoded raw-entities) in order."
  (let ((raw '()))
    (values
     (cl-ppcre:regex-replace-all
      *highlight-entity-scanner*
      text
      (lambda (target start end match-start match-end reg-starts reg-ends)
        (declare (ignore start end))
        (flet ((group (i)
                 (and (aref reg-starts i)
                      (subseq target (aref reg-starts i) (aref reg-ends i)))))
          (let ((named (group 0))
                (dec (group 1))
                (hex (group 2))
                (unknown (group 3)))
            (cond
              (named
               (cond ((string= named "lt") "<")
                     ((string= named "gt") ">")
                     ((string= named "amp") "&")
                     ((string= named "quot") "\"")
                     ((string= named "apos") "'")))
              (dec (entity-string (parse-integer dec :radix 10)))
              (hex (entity-string (parse-integer hex :radix 16)))
              (unknown
               (push (subseq target match-start match-end) raw)
               (string #\Nul)))))))
     (nreverse raw))))

(defun write-html-escaped (text stream &optional raw-entities)
  "Write TEXT to STREAM, escaping &, < and >.
When RAW-ENTITIES is a cons cell holding a list of raw entity strings,
each #\\Nul in TEXT pops and writes the next raw entity verbatim."
  (loop for ch across text do
    (cond
      ((and raw-entities (char= ch #\Nul))
       (write-string (pop (car raw-entities)) stream))
      ((char= ch #\&) (write-string "&amp;" stream))
      ((char= ch #\<) (write-string "&lt;" stream))
      ((char= ch #\>) (write-string "&gt;" stream))
      (t (write-char ch stream)))))

(defun write-hl-span (class text stream &optional raw-entities)
  "Write TEXT wrapped in <span class=\"CLASS\"> to STREAM, escaped."
  (write-string "<span class=\"" stream)
  (write-string class stream)
  (write-string "\">" stream)
  (write-html-escaped text stream raw-entities)
  (write-string "</span>" stream))

(defun hl-whitespace-p (ch)
  "Return true if CH is a Lisp whitespace character."
  (member ch '(#\Space #\Tab #\Newline #\Return #\Page)))

(defun hl-delimiter-p (ch)
  "Return true if CH ends a Lisp symbol token."
  (or (hl-whitespace-p ch)
      (find ch "()'`,\";")))

(defun scan-block-comment (code start len)
  "Return the index after a #| ... |# block comment starting at START.
Handles nested #| ... |# comments; stops at LEN if unclosed."
  (let ((i (+ start 2))
        (depth 1))
    (loop while (and (< i len) (> depth 0)) do
      (cond
        ((and (< (1+ i) len)
              (char= (char code i) #\#)
              (char= (char code (1+ i)) #\|))
         (incf depth)
         (incf i 2))
        ((and (< (1+ i) len)
              (char= (char code i) #\|)
              (char= (char code (1+ i)) #\#))
         (decf depth)
         (incf i 2))
        (t (incf i))))
    i))

(defun scan-string-literal (code start len)
  "Return the index after a string literal starting at START.
Backslash escapes the next character; stops at LEN if unclosed."
  (let ((i (1+ start)))
    (loop while (< i len) do
      (let ((ch (char code i)))
        (cond
          ((char= ch #\\)
           (incf i (if (< (1+ i) len) 2 1)))
          ((char= ch #\")
           (return (1+ i)))
          (t (incf i))))
      finally (return len))))

(defun defining-head-p (token)
  "Return true if TOKEN is <- or starts with def, case-insensitively."
  (or (string= token "<-")
      (and (>= (length token) 3)
           (string-equal token "def" :end1 3))))

(defun logic-var-p (token)
  "Return true if TOKEN is ? followed by a letter, digit or underscore."
  (and (>= (length token) 2)
       (char= (char token 0) #\?)
       (let ((c (char token 1)))
         (or (alphanumericp c) (char= c #\_)))))

(defun token-hl-class (token after-open)
  "Return the highlight CSS class for symbol TOKEN, or NIL for plain text.
AFTER-OPEN is true when TOKEN immediately follows an opening parenthesis."
  (cond
    ((and after-open (defining-head-p token)) "hl-d")
    ((and (> (length token) 1) (char= (char token 0) #\:)) "hl-k")
    ((logic-var-p token) "hl-v")
    ((cl-ppcre:scan *number-token-scanner* token) "hl-n")
    (t nil)))

(defun scan-symbol-token (code start len)
  "Return the index after a symbol token starting at START.
Respects |...| multiple escapes; an unclosed | runs to LEN."
  (let ((i start)
        (in-pipe nil))
    (loop while (< i len) do
      (let ((ch (char code i)))
        (cond
          (in-pipe
           (cond
             ((char= ch #\\)
              (incf i (if (< (1+ i) len) 2 1)))
             ((char= ch #\|)
              (setf in-pipe nil)
              (incf i))
             (t (incf i))))
          ((char= ch #\|)
           (setf in-pipe t)
           (incf i))
          ((hl-delimiter-p ch)
           (return i))
          (t (incf i))))
      finally (return len))))

(defun highlight-lisp (text)
  "Highlight Lisp and Prolog tokens in HTML code TEXT with hl-* spans.
Decodes HTML entities before scanning and escapes &, < and > on output;
callers must pass raw code text without existing HTML tags."
  (multiple-value-bind (code raw-list) (decode-for-highlight text)
    (let* ((raw-entities (list raw-list))
           (len (length code))
           (i 0)
           (after-open nil))
      (with-output-to-string (out)
        (loop while (< i len) do
          (let ((ch (char code i)))
            (cond
              ((hl-whitespace-p ch)
               (write-char ch out)
               (incf i))
              ;; A character literal: #\; #\" #\( are no delimiters.
              ((and (char= ch #\#) (< (1+ i) len)
                    (char= (char code (1+ i)) #\\))
               (let ((end (or (position-if #'hl-delimiter-p code
                                           :start (min len (+ i 3)))
                              len)))
                 (write-html-escaped (subseq code i end) out raw-entities)
                 (setf i end
                       after-open nil)))
              ((char= ch #\;)
               (let ((end (or (position #\Newline code :start i) len)))
                 (write-hl-span "hl-c" (subseq code i end) out raw-entities)
                 (setf i end
                       after-open nil)))
              ((and (char= ch #\#)
                    (< (1+ i) len)
                    (char= (char code (1+ i)) #\|))
               (let ((end (scan-block-comment code i len)))
                 (write-hl-span "hl-c" (subseq code i end) out raw-entities)
                 (setf i end
                       after-open nil)))
              ((char= ch #\")
               (let ((end (scan-string-literal code i len)))
                 (write-hl-span "hl-s" (subseq code i end) out raw-entities)
                 (setf i end
                       after-open nil)))
              ((char= ch #\()
               (write-char ch out)
               (incf i)
               (setf after-open t))
              ((hl-delimiter-p ch)
               (write-html-escaped (string ch) out raw-entities)
               (incf i)
               (setf after-open nil))
              (t
               (let* ((end (scan-symbol-token code i len))
                      (tok (subseq code i end))
                      (cls (token-hl-class tok after-open)))
                 (if cls
                     (write-hl-span cls tok out raw-entities)
                     (write-html-escaped tok out raw-entities))
                 (setf i end
                       after-open nil))))))))))

(defun normalize-org-blocks (html)
  "Replace Org inline-styled code divs in HTML with plain pre/code blocks.
Strips inner HTML tags while preserving entities."
  (cl-ppcre:regex-replace-all
   *org-block-scanner*
   html
   (lambda (target start end match-start match-end reg-starts reg-ends)
     (declare (ignore start end match-start match-end))
     (let* ((lang (subseq target (aref reg-starts 0) (aref reg-ends 0)))
            (inner (subseq target (aref reg-starts 1) (aref reg-ends 1)))
            (plain (cl-ppcre:regex-replace-all *html-tag-scanner* inner "")))
       (format nil "<pre><code class=\"language-~A\">~A</code></pre>"
               lang plain)))))

(defun highlight-html (html)
  "Normalize Org blocks and highlight Lisp/Prolog blocks in HTML.
Returns (values new-html count) where COUNT is the number of blocks
whose HTML changed.  Skips blocks that already contain class=\"hl-."
  (let ((count 0)
        (normalized (normalize-org-blocks html)))
    (values
     (cl-ppcre:regex-replace-all
      *md-block-scanner*
      normalized
      (lambda (target start end match-start match-end reg-starts reg-ends)
        (declare (ignore start end))
        (let ((lang (subseq target (aref reg-starts 0) (aref reg-ends 0)))
              (body (subseq target (aref reg-starts 1) (aref reg-ends 1))))
          (if (and (member lang *highlighted-languages* :test #'string=)
                   (not (search "class=\"hl-" body)))
              (let ((highlighted (highlight-lisp body)))
                (unless (string= highlighted body)
                  (incf count))
                (format nil "<pre><code class=\"language-~A\">~A</code></pre>"
                        lang highlighted))
              (subseq target match-start match-end)))))
     count)))

(defun highlight-site (public-dir)
  "Highlight Lisp and Prolog code blocks in every .html file under PUBLIC-DIR.
Rewrites only files whose content changes, as UTF-8, and returns the number
of blocks whose HTML changed in this run.  Idempotent on highlighted HTML."
  (let ((root (uiop:ensure-directory-pathname public-dir))
        (total 0))
    (labels ((process-file (file)
               (let ((html (uiop:read-file-string file
                                                  :external-format :utf-8)))
                 (multiple-value-bind (updated count)
                     (highlight-html html)
                   (incf total count)
                   (unless (string= updated html)
                     (with-open-file (s file :direction :output
                                             :if-exists :supersede
                                             :external-format :utf-8)
                       (write-string updated s))))))
             (walk (dir)
               (dolist (file (uiop:directory-files dir))
                 (when (string-equal (pathname-type file) "html")
                   (process-file file)))
               (dolist (sub (uiop:subdirectories dir))
                 (walk sub))))
      (walk root))
    total))
