;;;; Tests for Lisp and Prolog code highlighting.

(in-package #:vgsite-tests)

(def-suite highlight-tests :in vgsite-tests)
(in-suite highlight-tests)

(test highlights-each-token-kind
  (let ((input (format nil "(defun f (x) ;; note~%  ~
                            (list :k &quot;s&quot; ?v 42 x))"))
        (expected
          (format nil "(<span class=\"hl-d\">defun</span> f (x) ~
                       <span class=\"hl-c\">;; note</span>~%  ~
                       (list <span class=\"hl-k\">:k</span> ~
                       <span class=\"hl-s\">\"s\"</span> ~
                       <span class=\"hl-v\">?v</span> ~
                       <span class=\"hl-n\">42</span> x))")))
    (is (string= expected (highlight-lisp input)))))

(test rule-head-and-variables
  (is (string=
       (concatenate 'string
                    "(<span class=\"hl-d\">&lt;-</span> "
                    "(at-risk <span class=\"hl-v\">?p</span>) "
                    "(flooded <span class=\"hl-v\">?f</span>))")
       (highlight-lisp "(&lt;- (at-risk ?p) (flooded ?f))"))))

(test query-head-is-not-a-variable
  (is (string= "(?- (a <span class=\"hl-v\">?x</span>))"
               (highlight-lisp "(?- (a ?x))"))))

(test semicolon-in-a-string-is-not-a-comment
  (is (string=
       (concatenate 'string
                    "<span class=\"hl-s\">\"a;b\"</span> "
                    "<span class=\"hl-c\">; c</span>")
       (highlight-lisp "&quot;a;b&quot; ; c"))))

(test escaped-quote-stays-in-the-string
  (is (string= "<span class=\"hl-s\">\"s\\\"q\"</span> x"
               (highlight-lisp "&#34;s\\&#34;q&#34; x"))))

(test entities-survive
  (is (string= "(f <span class=\"hl-s\">\"&lt;x&gt; &amp;\"</span>)"
               (highlight-lisp "(f &quot;&lt;x&gt; &amp;&quot;)"))))

(test numbers-are-whole-tokens
  (is (string=
       (concatenate 'string
                    "(g field-3 <span class=\"hl-n\">1.5</span> "
                    "<span class=\"hl-n\">-2</span> "
                    "<span class=\"hl-n\">1/3</span> "
                    "<span class=\"hl-n\">2e10</span> x2)")
       (highlight-lisp "(g field-3 1.5 -2 1/3 2e10 x2)"))))

(test package-prefix-is-not-a-keyword
  (is (string= "(graph-db:select <span class=\"hl-k\">:x</span>)"
               (highlight-lisp "(graph-db:select :x)"))))

(test block-comment
  (is (string= "<span class=\"hl-c\">#| a ; b |#</span> c"
               (highlight-lisp "#| a ; b |# c"))))

(test string-spans-lines
  (is (string= (format nil "<span class=\"hl-s\">\"a~%b\"</span>")
               (highlight-lisp (format nil "&quot;a~%b&quot;")))))

(test def-head-any-case
  (is (string= "(<span class=\"hl-d\">DEF-VERTEX</span> pump ())"
               (highlight-lisp "(DEF-VERTEX pump ())"))))

(defparameter *hl-org-lisp-sample*
  (concatenate
   'string
   "<div class=\"src src-lisp\">" (string #\Newline)
   "<div class=\"highlight\"><pre tabindex=\"0\" "
   "style=\"color:#f8f8f2;background-color:#272822;-moz-tab-size:4;"
   "-o-tab-size:4;tab-size:4;-webkit-text-size-adjust:none;\">"
   "<code class=\"language-lisp\" data-lang=\"lisp\">"
   "<span style=\"display:flex;\"><span>(&lt;- (a ?x) "
   "<span style=\"color:#e6db74\">&#34;s;\\&#34;q&#34;</span> "
   "(b ?x)) <span style=\"color:#75715e\">; c &amp; d</span>"
   "</span></span></code></pre></div>" (string #\Newline)
   "</div>"))

(defparameter *hl-org-sh-sample*
  (concatenate
   'string
   "<div class=\"src src-sh\">" (string #\Newline)
   "<div class=\"highlight\"><pre tabindex=\"0\" "
   "style=\"color:#f8f8f2;background-color:#272822;\">"
   "<code class=\"language-sh\" data-lang=\"sh\">"
   "<span style=\"display:flex;\"><span>"
   "<span style=\"color:#66d9ef\">echo</span> hi"
   "</span></span></code></pre></div>" (string #\Newline)
   "</div>"))

(defparameter *hl-md-sh-block*
  (concatenate 'string
               "<pre><code class=\"language-sh\">"
               "echo &quot;&lt;x&gt;&quot; &amp; y</code></pre>"))

(defparameter *hl-notes-text*
  "<pre><code class=\"language-lisp\">(defun stay (x) x)</code></pre>")

(defun write-hl-fixture-file (dir relpath text)
  "Write TEXT as UTF-8 to RELPATH under DIR, creating parent directories."
  (let ((path (merge-pathnames relpath dir)))
    (ensure-directories-exist path)
    (with-open-file (s path :direction :output :if-exists :supersede
                            :external-format :utf-8)
      (write-string text s))
    path))

(defun make-hl-site-fixture (dir)
  "Populate DIR with page/index.html and notes.txt for highlight-site tests."
  (let ((html (format nil
                      "<html><body>~%~
                       <pre><code class=\"language-lisp\">~
                       (defun f (x) x)</code></pre>~%~
                       ~A~%~
                       ~A~%~
                       ~A~%~
                       </body></html>~%"
                      *hl-md-sh-block*
                      *hl-org-lisp-sample*
                      *hl-org-sh-sample*)))
    (values (write-hl-fixture-file dir "page/index.html" html)
            (write-hl-fixture-file dir "notes.txt" *hl-notes-text*))))

(test site-highlights-markdown-lisp
  (with-temp-dir (dir)
    (multiple-value-bind (page notes) (make-hl-site-fixture dir)
      (declare (ignore notes))
      (is (= 2 (highlight-site dir)))
      (let ((out (uiop:read-file-string page :external-format :utf-8)))
        (is (search "<pre><code class=\"language-lisp\">(<span class=\"hl-d\">"
                    out))))))

(test site-leaves-other-languages
  (with-temp-dir (dir)
    (multiple-value-bind (page notes) (make-hl-site-fixture dir)
      (declare (ignore notes))
      (highlight-site dir)
      (let ((out (uiop:read-file-string page :external-format :utf-8)))
        (is (search *hl-md-sh-block* out))))))

(test site-normalises-org-blocks
  (with-temp-dir (dir)
    (multiple-value-bind (page notes) (make-hl-site-fixture dir)
      (declare (ignore notes))
      (highlight-site dir)
      (let ((out (uiop:read-file-string page :external-format :utf-8)))
        (is (null (search "class=\"src" out)))
        (is (null (search "style=" out)))
        (is (null (search "data-lang" out)))
        (is (search "<pre><code class=\"language-sh\">echo hi</code></pre>"
                    out))
        (is (search "<span class=\"hl-s\">\"s;\\\"q\"</span>" out))))))

(test site-highlights-prolog-and-common-lisp
  (with-temp-dir (dir)
    (let ((page (write-hl-fixture-file
                 dir "index.html"
                 (concatenate
                  'string
                  "<pre><code class=\"language-prolog\">"
                  "(&lt;- (a ?x) (b ?x))</code></pre>"
                  "<pre><code class=\"language-common-lisp\">"
                  "(defun g () :ok)</code></pre>"))))
      (is (= 2 (highlight-site dir)))
      (let ((out (uiop:read-file-string page :external-format :utf-8)))
        (is (search "language-prolog\">(<span class=\"hl-d\">&lt;-</span>"
                    out))
        (is (search "language-common-lisp\">(<span class=\"hl-d\">defun</span>"
                    out))))))

(test site-is-idempotent
  (with-temp-dir (dir)
    (multiple-value-bind (page notes) (make-hl-site-fixture dir)
      (is (= 2 (highlight-site dir)))
      (let ((page-1 (uiop:read-file-string page :external-format :utf-8))
            (notes-1 (uiop:read-file-string notes :external-format :utf-8)))
        (is (= 0 (highlight-site dir)))
        (is (string= page-1
                     (uiop:read-file-string page :external-format :utf-8)))
        (is (string= notes-1
                     (uiop:read-file-string notes :external-format :utf-8)))))))

(test site-ignores-non-html
  (with-temp-dir (dir)
    (multiple-value-bind (page notes) (make-hl-site-fixture dir)
      (declare (ignore page))
      (highlight-site dir)
      (is (string= *hl-notes-text*
                   (uiop:read-file-string notes :external-format :utf-8))))))

;;; Found in review (theme plan, Task 4).

(test character-literals-are-plain
  ;; #\; is no comment, #\" no string and #\( no list.
  (is (string= "(char= c #\\;) <span class=\"hl-c\">; done</span>"
               (highlight-lisp "(char= c #\\;) ; done")))
  (is (string= "(list #\\\" x)"
               (highlight-lisp "(list #\\&quot; x)")))
  (is (string= "(f #\\( defun)"
               (highlight-lisp "(f #\\( defun)")))
  (is (string= "(g #\\Space)"
               (highlight-lisp "(g #\\Space)"))))

(test out-of-range-entity-is-a-replacement-character
  ;; As a browser shows it.
  (let ((fffd (string (code-char #xFFFD))))
    (is (string= fffd (highlight-lisp "&#9999999;")))
    (is (string= fffd (highlight-lisp "&#x110000;")))
    (is (string= fffd (highlight-lisp "&#xD800;")))))

(test unknown-named-entities-survive-verbatim
  (is (string= "(f a&nbsp;b)" (highlight-lisp "(f a&nbsp;b)")))
  (is (string= "x &hellip; y" (highlight-lisp "x &hellip; y")))
  (is (string= "a&amp;nbsp<span class=\"hl-c\">;b</span>"
               (highlight-lisp "a&amp;nbsp;b"))))

(test pipe-escaped-symbols-are-single-tokens
  (is (string= "(foo |a;b| bar)" (highlight-lisp "(foo |a;b| bar)")))
  (is (string= (concatenate 'string
                            "(f <span class=\"hl-k\">:|a b|</span> "
                            "<span class=\"hl-n\">1</span>)")
               (highlight-lisp "(f :|a b| 1)")))
  (is (string= "ab|c d|e x" (highlight-lisp "ab|c d|e x")))
  (is (string= "x |a;b" (highlight-lisp "x |a;b"))))

(test unchanged-block-counts-zero
  (with-temp-dir (dir)
    (write-hl-fixture-file
     dir "index.html"
     "<pre><code class=\"language-lisp\">(a b)</code></pre>")
    (is (= 0 (highlight-site dir)))
    (is (= 0 (highlight-site dir)))))

(test backslash-escapes-the-next-character
  ;; Outside |...| too, the reader takes the character after \ as part
  ;; of the symbol (#5).
  (is (string= "(f a\\;b c)" (highlight-lisp "(f a\\;b c)")))
  (is (string= "a\\|b c" (highlight-lisp "a\\|b c"))))

(test raw-nul-is-a-replacement-character
  ;; A browser shows a raw NUL in text as U+FFFD, as &#0; already is;
  ;; it must not be taken for an unknown entity's place (#5).
  (let ((nul (string (code-char 0)))
        (fffd (string (code-char #xFFFD))))
    (is (string= (concatenate 'string "a" fffd "b &nbsp; c")
                 (highlight-lisp
                  (concatenate 'string "a" nul "b &nbsp; c"))))))
