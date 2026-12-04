;;;; Placing pages and rewriting relative links (plan Task 3).

(in-package #:vgsite)

(defun ensure-trailing-slash (string)
  "Return STRING with a trailing slash added when missing.  Returns a
string; an empty STRING becomes \"/\"."
  (if (and (plusp (length string))
           (char= #\/ (char string (1- (length string)))))
      string
      (concatenate 'string string "/")))

(defun effective-slug (page-spec)
  "Resolve the output slug of PAGE-SPEC, falling back to SOURCE's file
name.  Returns a non-empty string, or signals an error when PAGE-SPEC is
an unexpanded glob with no :SLUG."
  (let ((slug (or (page-spec-slug page-spec)
                  (let ((src (page-spec-source page-spec)))
                    (when (and src (not (wildcard-segment-p src)))
                      (pathname-name (uiop:parse-unix-namestring src)))))))
    (unless (and (stringp slug) (plusp (length slug)))
      (error "page-spec ~S has no concrete slug" page-spec))
    (string-trim "/" slug)))

(defun page-url (site page-spec)
  "Build the public URL of PAGE-SPEC on SITE.  Returns a URL string ending
in \"/\" (the section URL itself when slug is \"_index\"); signals an error
if PAGE-SPEC is an unexpanded glob without a slug."
  (let ((base (ensure-trailing-slash (site-base-url site)))
        (section (string-trim "/" (page-spec-section page-spec)))
        (slug (effective-slug page-spec)))
    (cond
      ((string= slug "_index")
       (if (zerop (length section))
           base
           (format nil "~A~A/" base section)))
      ((zerop (length section))
       (format nil "~A~A/" base slug))
      (t
       (format nil "~A~A/~A/" base section slug)))))

(defun utf8-octets-to-string (octets)
  "Decode byte vector OCTETS as UTF-8 and return a string.  Malformed byte
sequences are preserved byte-for-byte with CODE-CHAR rather than signalling."
  (let ((len (length octets))
        (i 0))
    (with-output-to-string (out)
      (loop while (< i len) do
        (let ((b0 (aref octets i)))
          (cond
            ((< b0 #x80)
             (write-char (code-char b0) out)
             (incf i))
            ((and (<= #xC2 b0 #xDF) (< (1+ i) len)
                  (= #x80 (logand #xC0 (aref octets (1+ i)))))
             (write-char (code-char (logior (ash (logand b0 #x1F) 6)
                                            (logand (aref octets (1+ i))
                                                    #x3F)))
                         out)
             (incf i 2))
            ((and (= (logand b0 #xF0) #xE0) (< (+ i 2) len)
                  (= #x80 (logand #xC0 (aref octets (1+ i))))
                  (= #x80 (logand #xC0 (aref octets (+ i 2)))))
             (write-char (code-char (logior (ash (logand b0 #x0F) 12)
                                            (ash (logand (aref octets (1+ i))
                                                         #x3F)
                                                 6)
                                            (logand (aref octets (+ i 2))
                                                    #x3F)))
                         out)
             (incf i 3))
            ((and (<= #xF0 b0 #xF4) (< (+ i 3) len)
                  (= #x80 (logand #xC0 (aref octets (1+ i))))
                  (= #x80 (logand #xC0 (aref octets (+ i 2))))
                  (= #x80 (logand #xC0 (aref octets (+ i 3)))))
             (write-char (code-char (logior (ash (logand b0 #x07) 18)
                                            (ash (logand (aref octets (1+ i))
                                                         #x3F)
                                                 12)
                                            (ash (logand (aref octets (+ i 2))
                                                         #x3F)
                                                 6)
                                            (logand (aref octets (+ i 3))
                                                    #x3F)))
                         out)
             (incf i 4))
            (t
             (write-char (code-char b0) out)
             (incf i))))))))

(defun percent-decode (string)
  "Decode %HH hex escapes in STRING as UTF-8 and return the decoded string.
Bare % characters not followed by two hex digits are left unchanged."
  (let ((len (length string))
        (i 0))
    (with-output-to-string (out)
      (loop while (< i len) do
        (if (and (char= #\% (char string i))
                 (< (+ i 2) len)
                 (digit-char-p (char string (1+ i)) 16)
                 (digit-char-p (char string (+ i 2)) 16))
            (let ((bytes (make-array 4 :element-type '(unsigned-byte 8)
                                       :adjustable t :fill-pointer 0)))
              (loop while (and (< (+ i 2) len)
                               (char= #\% (char string i))
                               (digit-char-p (char string (1+ i)) 16)
                               (digit-char-p (char string (+ i 2)) 16))
                    do (vector-push-extend
                        (+ (* 16 (digit-char-p (char string (1+ i)) 16))
                           (digit-char-p (char string (+ i 2)) 16))
                        bytes)
                       (incf i 3))
              (write-string (utf8-octets-to-string bytes) out))
            (progn
              (write-char (char string i) out)
              (incf i)))))))

(defun url-safe-path-char-p (ch)
  "Test whether CH may appear unescaped in a URL path.  Returns generalized
boolean; \"/\" is treated as safe so path separators stay intact."
  (or (alphanumericp ch)
      (find ch "-._~:@!$&'()*+,;=/" :test #'char=)))

(defun encode-url-path (path)
  "Percent-encode characters in PATH that are unsafe in a URL path.
Returns a URL path string; callers must pass a decoded path or existing %
signs will be encoded to %25."
  (with-output-to-string (out)
    (loop for ch across path do
      (if (url-safe-path-char-p ch)
          (write-char ch out)
          (let ((code (char-code ch)))
            (cond
              ((< code #x80)
               (format out "%~2,'0X" code))
              ((< code #x800)
               (format out "%~2,'0X%~2,'0X"
                       (logior #xC0 (ash code -6))
                       (logior #x80 (logand code #x3F))))
              ((< code #x10000)
               (format out "%~2,'0X%~2,'0X%~2,'0X"
                       (logior #xE0 (ash code -12))
                       (logior #x80 (logand (ash code -6) #x3F))
                       (logior #x80 (logand code #x3F))))
              (t
               (format out "%~2,'0X%~2,'0X%~2,'0X%~2,'0X"
                       (logior #xF0 (ash code -18))
                       (logior #x80 (logand (ash code -12) #x3F))
                       (logior #x80 (logand (ash code -6) #x3F))
                       (logior #x80 (logand code #x3F))))))))))

(defun relative-file-target-p (target)
  "Test whether link destination TARGET names a relative file path.
Returns T or NIL; schemes (http:, mailto:), root paths (/...) and fragment
links (#...) all return NIL."
  (and (plusp (length target))
       (not (char= #\# (char target 0)))
       (not (char= #\/ (char target 0)))
       (not (cl-ppcre:scan "^[A-Za-z][A-Za-z0-9+.-]*:" target))))

(defun split-fragment (target)
  "Split TARGET at its first # into (VALUES PATH FRAGMENT).  FRAGMENT
includes the leading # when present and is \"\" otherwise."
  (let ((pos (position #\# target)))
    (if pos
        (values (subseq target 0 pos) (subseq target pos))
        (values target ""))))

(defun resolve-relative-target (target resolver)
  "Resolve relative link TARGET through RESOLVER while keeping its #fragment.
Returns the resolved URL string; RESOLVER receives the percent-decoded path
without the fragment."
  (multiple-value-bind (raw-path fragment) (split-fragment target)
    (concatenate 'string
                 (funcall resolver (percent-decode raw-path))
                 fragment)))

(defun parse-markdown-dest (inside-parens)
  "Split Markdown link destination INSIDE-PARENS into (VALUES DEST SUFFIX).
SUFFIX holds any trailing quoted title with its leading space; unquoted
spaces are kept as part of DEST."
  (let ((trimmed (string-trim '(#\Space #\Tab) inside-parens)))
    (or (cl-ppcre:register-groups-bind (dest suffix)
            ("^<([^>\\n]*)>([ \\t]+(?:\"[^\"\\n]*\"|'[^'\\n]*'))?$" trimmed)
          (values dest (or suffix "")))
        (cl-ppcre:register-groups-bind (dest suffix)
            ("^([^\\s]+?)([ \\t]+(?:\"[^\"\\n]*\"|'[^'\\n]*'))$" trimmed)
          (values dest suffix))
        (values trimmed ""))))

(defparameter *markdown-token-scanner*
  (cl-ppcre:create-scanner
   (concatenate
    'string
    "(?m)^[ ]{0,3}(?:`{3,}|~{3,})[^\\n]*\\n(?s:.*?)"
    "(?:^[ ]{0,3}(?:`{3,}|~{3,})[ \\t]*$|\\z)"
    "|(?<!`)(`+)(?!`)(?:(?!(?<!`)\\1(?!`))[^\\n])+?(?<!`)\\1(?!`)"
    ;; A label may wrap onto the next line, but not across a blank one.
    "|(!?)\\[((?:[^\\[\\]\\n]|\\n(?![ \\t]*\\n)"
    "|!\\[[^\\[\\]\\n]*\\]\\([^()\\n]*\\))*)\\]"
    "\\(((?:[^()\\n]|\\([^()\\n]*\\))+)\\)"))
  "Scanner matching Markdown code blocks/spans and inline links or images.")

(defun rewrite-markdown-links (text resolver)
  "Rewrite relative Markdown links and images in TEXT using RESOLVER.
Returns the rewritten Markdown string; fenced code blocks and inline code
spans are left untouched."
  (cl-ppcre:regex-replace-all
   *markdown-token-scanner*
   text
   (lambda (match ticks bang label inside-parens)
     (declare (ignore ticks))
     (if (null label)
         match
         (let ((new-label (if (and (string= bang "") (search "![" label))
                              (rewrite-markdown-links label resolver)
                              label)))
           (multiple-value-bind (dest suffix)
               (parse-markdown-dest inside-parens)
             (cond
               ((relative-file-target-p dest)
                (format nil "~A[~A](~A~A)"
                        bang new-label
                        (resolve-relative-target dest resolver)
                        suffix))
               ((not (string= new-label label))
                (format nil "~A[~A](~A)" bang new-label inside-parens))
               (t match))))))
   :simple-calls t))

(defparameter *org-token-scanner*
  (cl-ppcre:create-scanner
   (concatenate
    'string
    "(?mi)^[ \\t]*#\\+begin_(?:src|example)\\b(?s:.*?)"
    "^[ \\t]*#\\+end_(?:src|example)\\b"
    "|\\[\\[([^\\[\\]\\n]+?)(?:\\]\\[([^\\[\\]\\n]*))?\\]\\]"))
  "Scanner matching Org source/example blocks and bracketed links.")

(defun rewrite-org-links (text resolver)
  "Rewrite relative Org file links in TEXT using RESOLVER.  Returns the
rewritten Org string; bare [[heading]] links without a file: prefix or
description are left untouched."
  (cl-ppcre:regex-replace-all
   *org-token-scanner*
   text
   (lambda (match raw desc)
     (cond
       ((null raw) match)
       ((and (>= (length raw) 5) (string-equal "file:" raw :end2 5))
        (let ((dest (subseq raw 5)))
          (if (relative-file-target-p dest)
              (let ((url (resolve-relative-target dest resolver)))
                (if desc
                    (format nil "[[~A][~A]]" url desc)
                    (format nil "[[~A]]" url)))
              match)))
       ((and desc
             (plusp (length raw))
             (not (char= #\* (char raw 0)))
             (relative-file-target-p raw))
        (format nil "[[~A][~A]]"
                (resolve-relative-target raw resolver) desc))
       (t match)))
   :simple-calls t))

(defun rewrite-links (text format resolver)
  "Rewrite relative file links in TEXT of FORMAT (:MARKDOWN or :ORG) via
RESOLVER.  Returns the rewritten string; RESOLVER is called with the decoded
path without #fragment, and an unknown FORMAT signals a TYPE-ERROR."
  (ecase format
    (:markdown (rewrite-markdown-links text resolver))
    (:org (rewrite-org-links text resolver))))

(defun split-unix-segments (path)
  "Split Unix path string PATH on \"/\" into non-empty segments.  Returns a
list of strings; leading, trailing and repeated slashes are ignored."
  (loop for seg in (uiop:split-string path :separator '(#\/))
        when (and (plusp (length seg)) (not (string= seg ".")))
          collect seg))

(defun source-dir-segments (source-file)
  "Extract the directory segments of repo-relative SOURCE-FILE.  Returns a
list of directory name strings; pass a trailing slash (\"docs/\") when
SOURCE-FILE names a directory rather than a file."
  (let* ((str (etypecase source-file
                (pathname (namestring source-file))
                (string source-file)))
         (slash (position #\/ str :from-end t)))
    (if slash
        (split-unix-segments (subseq str 0 slash))
        '())))

(defun normalize-repo-path (base-segments rel-path)
  "Resolve REL-PATH against BASE-SEGMENTS within a repository root.  Returns
a normalized slash-separated path string; \"..\" segments above the repo
root are clamped at the root."
  (let ((stack (reverse base-segments)))
    (dolist (seg (uiop:split-string rel-path :separator '(#\/)))
      (cond
        ((or (zerop (length seg)) (string= seg ".")) nil)
        ((string= seg "..") (when stack (pop stack)))
        (t (push seg stack))))
    (format nil "~{~A~^/~}" (nreverse stack))))

(defun make-resolver (site repo sha source-file published)
  "Create a link resolver for SOURCE-FILE in REPO at SHA using PUBLISHED.
Returns a function of one relative path returning a URL string; PUBLISHED
must key entries as \"<repo>:<path>\" or they fall back to GitHub."
  (declare (ignorable site))
  (let ((repo-name (etypecase repo
                     (repo (repo-name repo))
                     (string repo)))
        (base-segs (source-dir-segments source-file)))
    ;; PATH arrives decoded (RESOLVE-RELATIVE-TARGET); decoding again
    ;; would turn a file named a%20b.md into a b.md.
    (lambda (path)
      (let* ((resolved (normalize-repo-path base-segs path))
             (key (format nil "~A:~A" repo-name resolved)))
        (or (gethash key published)
            (format nil "https://github.com/kraison/~A/blob/~A/~A"
                    repo-name sha (encode-url-path resolved)))))))

(defun wildcard-segment-p (segment)
  "Test whether path SEGMENT contains a glob wildcard (* or {a,b}).
Returns generalized boolean; ** across directories is not treated specially."
  (or (find #\* segment)
      (and (find #\{ segment) (find #\} segment))))

(defun segment-scanner (pattern)
  "Compile glob segment PATTERN (* and {a,b}) into an anchored PPCRE scanner.
Returns a scanner function; dotfiles are excluded by callers unless PATTERN
itself starts with \".\"."
  (let ((len (length pattern))
        (i 0))
    (cl-ppcre:create-scanner
     (with-output-to-string (re)
       (write-char #\^ re)
       (loop while (< i len) do
         (let ((ch (char pattern i)))
           (cond
             ((char= ch #\*)
              (write-string "[^/]*" re)
              (incf i))
             ((and (char= ch #\{) (position #\} pattern :start (1+ i)))
              (let* ((end (position #\} pattern :start (1+ i)))
                     (alts (uiop:split-string (subseq pattern (1+ i) end)
                                              :separator '(#\,))))
                (write-string "(?:" re)
                (loop for (alt . more) on alts do
                  (write-string (cl-ppcre:quote-meta-chars alt) re)
                  (when more (write-char #\| re)))
                (write-char #\) re)
                (setf i (1+ end))))
             (t
              (write-string (cl-ppcre:quote-meta-chars (string ch)) re)
              (incf i)))))
       (write-char #\$ re)))))

(defun dir-basename (dir-pathname)
  "Return the final directory component name of DIR-PATHNAME as a string.
DIR-PATHNAME must be in directory form (ending in \"/\")."
  (first (last (pathname-directory dir-pathname))))

(defun match-glob-segments (dir segments prefix)
  "Match pattern SEGMENTS under directory pathname DIR with path PREFIX.
Returns a sorted list of repo-relative Unix path strings; symbolic links to
missing files are ignored by directory listing."
  (let ((seg (first segments))
        (rest-segs (rest segments))
        (allow-dot (and (plusp (length (first segments)))
                        (char= #\. (char (first segments) 0)))))
    (if rest-segs
        (if (wildcard-segment-p seg)
            (let ((scanner (segment-scanner seg))
                  (results '()))
              (dolist (sub (uiop:subdirectories dir))
                (let ((name (dir-basename sub)))
                  (when (and name
                             (or allow-dot (not (char= #\. (char name 0))))
                             (cl-ppcre:scan scanner name))
                    (let ((next-prefix (if prefix
                                           (format nil "~A/~A" prefix name)
                                           name)))
                      (setf results
                            (nconc results
                                   (match-glob-segments sub rest-segs
                                                        next-prefix)))))))
              (sort results #'string<))
            (let ((sub (merge-pathnames
                        (uiop:ensure-directory-pathname seg) dir)))
              (if (uiop:directory-exists-p sub)
                  (match-glob-segments
                   sub rest-segs
                   (if prefix (format nil "~A/~A" prefix seg) seg))
                  '())))
        (if (wildcard-segment-p seg)
            (let ((scanner (segment-scanner seg))
                  (results '()))
              (dolist (file (uiop:directory-files dir))
                (let ((name (file-namestring file)))
                  (when (and (plusp (length name))
                             (or allow-dot (not (char= #\. (char name 0))))
                             (cl-ppcre:scan scanner name))
                    (push (if prefix (format nil "~A/~A" prefix name) name)
                          results))))
              (sort results #'string<))
            (let* ((rel (if prefix (format nil "~A/~A" prefix seg) seg))
                   (file (merge-pathnames (uiop:parse-unix-namestring seg)
                                          dir)))
              (if (uiop:file-exists-p file)
                  (list rel)
                  '()))))))

(defun expand-repo-pattern (src-root pattern &key (must-exist t))
  "Expand repo-relative PATTERN (literal or glob) against SRC-ROOT.  Returns
a sorted list of relative path strings; when MUST-EXIST is true, a literal
pattern whose file is absent signals an error."
  (let* ((segs (split-unix-segments pattern))
         (has-wild (some #'wildcard-segment-p segs))
         (matches (and segs (match-glob-segments src-root segs nil))))
    (when (and must-exist (not has-wild) (null matches))
      (error "source file ~S does not exist under ~A" pattern src-root))
    matches))

(defun glob-weight (spec-index file-index)
  "The weight of the FILE-INDEXth match of the SPEC-INDEXth page spec, a
glob with no weight of its own: after any page weighted by hand, in
manifest order, then file order (#5)."
  (+ 10000 (* 1000 spec-index) file-index))

(defun expand-page-specs (src-root specs)
  "Expand globs in SPECS against SRC-ROOT into concrete PAGE-SPEC values.
Returns a list of PAGE-SPECs in order; when two specs name the same source
file, the first spec wins.  A glob's files without a weight get
GLOB-WEIGHTs, so its folder sorts where the manifest lists it."
  (let ((seen (make-hash-table :test 'equal))
        (out '()))
    (loop for spec in specs
          for spec-index from 0
          for src = (page-spec-source spec)
          for globp = (some #'wildcard-segment-p (split-unix-segments src))
          do (loop for rel in (expand-repo-pattern src-root src
                                                   :must-exist t)
                   for file-index from 0
                   unless (gethash rel seen)
                     do (setf (gethash rel seen) t)
                        (push (make-page-spec
                               :source rel
                               :section (page-spec-section spec)
                               :slug (or (page-spec-slug spec)
                                         (pathname-name
                                          (uiop:parse-unix-namestring rel)))
                               :title (page-spec-title spec)
                               :weight (or (page-spec-weight spec)
                                           (and globp
                                                (glob-weight spec-index
                                                             file-index)))
                               :split (page-spec-split spec))
                              out)))
    (nreverse out)))

(defun expand-asset-paths (src-root patterns)
  "Expand asset PATTERNS against SRC-ROOT into unique repo-relative paths.
Returns a list of path strings in order; missing literal assets signal an
error."
  (let ((seen (make-hash-table :test 'equal))
        (out '()))
    (dolist (pat patterns (nreverse out))
      (dolist (rel (expand-repo-pattern src-root pat :must-exist t))
        (unless (gethash rel seen)
          (setf (gethash rel seen) t)
          (push rel out))))))

(defun page-format-and-ext (source-path)
  "Determine content format and extension from SOURCE-PATH's file type.
Returns (VALUES FORMAT EXT); signals an error unless the extension is md,
markdown or org."
  (let ((type (pathname-type (uiop:parse-unix-namestring source-path))))
    (cond
      ((or (string-equal type "md") (string-equal type "markdown"))
       (values :markdown "md"))
      ((string-equal type "org")
       (values :org "org"))
      (t
       (error "unsupported page file type in ~S" source-path)))))

(defun extract-first-heading (text format)
  "Find the document title in TEXT for FORMAT (:MARKDOWN or :ORG).  Returns
the heading or #+TITLE: string, or NIL when TEXT contains no heading."
  (ecase format
    (:markdown
     (let ((stripped (cl-ppcre:regex-replace-all
                      (concatenate
                       'string
                       "(?m)^[ ]{0,3}(?:`{3,}|~{3,})[^\\n]*\\n(?s:.*?)"
                       "(?:^[ ]{0,3}(?:`{3,}|~{3,})[ \\t]*$|\\z)")
                      text "")))
       ;; An ATX heading, or a setext H1 (a line underlined with =).
       (cl-ppcre:register-groups-bind (atx setext)
           ((concatenate 'string
                         "(?m)^(?:#{1,6}[ \\t]+(.+?)(?:[ \\t]+#+)?"
                         "|(\\S[^\\n]*?)[ \\t]*\\n[ \\t]*=+)[ \\t]*$")
            stripped)
         ;; A title is printed as plain text: `code` loses its ticks.
         (cl-ppcre:regex-replace-all "`+([^`]*)`+" (or atx setext) "\\1"))))
    (:org
     (or (cl-ppcre:register-groups-bind (title)
             ("(?mi)^[ \\t]*#\\+title:[ \\t]*(.+?)[ \\t]*$" text)
           title)
         (let ((stripped (cl-ppcre:regex-replace-all
                          (concatenate
                           'string
                           "(?mi)^[ \\t]*#\\+begin_(?:src|example)\\b"
                           "(?s:.*?)^[ \\t]*#\\+end_(?:src|example)\\b")
                          text "")))
           (cl-ppcre:register-groups-bind (heading)
               ("(?m)^\\*+[ \\t]+(.+?)[ \\t]*$" stripped)
             heading))))))

(defun yaml-quote (string)
  "Format STRING as a double-quoted YAML scalar.  Returns the quoted string;
control characters other than tab, CR and LF are not escaped."
  (with-output-to-string (out)
    (write-char #\" out)
    (loop for ch across string do
      (case ch
        (#\\ (write-string "\\\\" out))
        (#\" (write-string "\\\"" out))
        (#\Newline (write-string "\\n" out))
        (#\Return (write-string "\\r" out))
        (#\Tab (write-string "\\t" out))
        (otherwise (write-char ch out))))
    (write-char #\" out)))

(defun yaml-source-value (source-tag)
  "Format SOURCE-TAG (<repo>/<path>@<sha>) as a YAML value.  Returns the
plain scalar when safe, or a quoted string if SOURCE-TAG contains YAML
metacharacters."
  (if (or (search ": " source-tag)
          (search " #" source-tag)
          (find #\" source-tag))
      (yaml-quote source-tag)
      source-tag))

(defun format-markdown-page (title weight source-tag body)
  "Prepend YAML front matter (TITLE, optional WEIGHT, SOURCE-TAG) to BODY.
Returns the complete Markdown file content; existing YAML front matter in
BODY is not stripped."
  (with-output-to-string (out)
    (format out "---~%title: ~A~%" (yaml-quote title))
    (when weight
      (format out "weight: ~A~%" weight))
    (format out "source: ~A~%---~%" (yaml-source-value source-tag))
    (unless (or (zerop (length body)) (char= #\Newline (char body 0)))
      (terpri out))
    (write-string body out)))

(defun strip-org-title (text)
  "Remove any existing #+TITLE: keyword lines from Org TEXT.  Returns the
remaining Org string; matching is case-insensitive at line start."
  (cl-ppcre:regex-replace-all "(?mi)^[ \\t]*#\\+title:[^\\n]*\\n?" text ""))

(defun format-org-page (title weight source-tag body)
  "Prepend #+TITLE:, optional #+WEIGHT: and #+SOURCE: lines to Org BODY.
Returns the complete Org file content; callers should strip old #+TITLE:
lines from BODY first."
  (with-output-to-string (out)
    (format out "#+TITLE: ~A~%" title)
    (when weight
      (format out "#+WEIGHT: ~A~%" weight))
    (format out "#+SOURCE: ~A~%" source-tag)
    (write-string body out)))

(defun root-relative (url)
  "Return URL without its scheme and host, so a link stays on whatever
host serves the page: a local preview or the site.  A URL with no host
comes back unchanged."
  (cl-ppcre:regex-replace "^[A-Za-z][A-Za-z0-9+.-]*://[^/]*" url ""))

(defun strip-leading-h1 (text)
  "Return Markdown TEXT without its first heading when, after any blank
lines, it opens TEXT and is an H1: a `# ` line or a line underlined
with =.  The page's title carries it."
  (cl-ppcre:regex-replace
   (concatenate 'string
                "\\A(?:[ \\t]*\\n)*"
                "(?:# [^\\n]*|\\S[^\\n]*\\n[ \\t]*=+[ \\t]*)(?:\\n|\\z)")
   text ""))

(defun section-path (section &rest parts)
  "Join SECTION, its slashes trimmed, and PARTS with /, skipping empty
strings.  Returns a relative path string without a type."
  (format nil "~{~A~^/~}"
          (remove "" (cons (string-trim "/" section) parts)
                  :test #'string=)))

(defun write-content-file (content-root rel-out text)
  "Write TEXT to REL-OUT under CONTENT-ROOT, creating directories, and
return the file's pathname.  An existing file is replaced."
  (let ((out-file (merge-pathnames (uiop:parse-unix-namestring rel-out)
                                   content-root)))
    (ensure-directories-exist out-file)
    (with-open-file (s out-file :direction :output :if-exists :supersede
                                :external-format :utf-8)
      (write-string text s))
    out-file))

(defun place-pages (site repo sha src-dir content-dir static-dir
                    &key (published (make-hash-table :test 'equal)))
  "Write REPO's pages from SRC-DIR to CONTENT-DIR and copy its assets to
STATIC-DIR.  Returns the list of written page pathnames.  PUBLISHED gains
every page and asset, as root-relative URLs, before any link is
rewritten.  A page-spec with :SPLIT :CHAPTERS becomes a section of its
own, its preface the _index and one page per chapter; every Org page's
headings get stable ids."
  (let* ((src-root (uiop:ensure-directory-pathname src-dir))
         (content-root (uiop:ensure-directory-pathname content-dir))
         (static-root (uiop:ensure-directory-pathname static-dir))
         (repo-name (repo-name repo))
         (base-url (ensure-trailing-slash (site-base-url site)))
         (specs (expand-page-specs src-root (repo-pages repo)))
         (assets (expand-asset-paths src-root (repo-assets repo)))
         (written '()))
    (dolist (spec specs)
      (setf (gethash (format nil "~A:~A" repo-name (page-spec-source spec))
                     published)
            (root-relative (page-url site spec))))
    (dolist (rel assets)
      (setf (gethash (format nil "~A:~A" repo-name rel) published)
            (root-relative (format nil "~Asrc/~A/~A" base-url repo-name
                                   (encode-url-path rel)))))
    (dolist (rel assets)
      (let ((src-file (merge-pathnames (uiop:parse-unix-namestring rel)
                                       src-root))
            (dst-file (merge-pathnames
                       (uiop:parse-unix-namestring
                        (format nil "src/~A/~A" repo-name rel))
                       static-root)))
        (ensure-directories-exist dst-file)
        (uiop:copy-file src-file dst-file)))
    (dolist (spec specs (nreverse written))
      (let* ((source (page-spec-source spec))
             (fmt (page-format-and-ext source))
             (raw (uiop:read-file-string
                   (merge-pathnames (uiop:parse-unix-namestring source)
                                    src-root)
                   :external-format :utf-8))
             (source-tag (format nil "~A/~A@~A" repo-name source sha))
             (resolver (make-resolver site repo sha source published))
             (section (page-spec-section spec))
             (slug (effective-slug spec))
             (title (or (page-spec-title spec)
                        (extract-first-heading raw fmt)
                        slug)))
        (flet ((emit (path text)
                 (push (write-content-file content-root path text)
                       written)))
          (cond
            ((and (eq fmt :org) (eq (page-spec-split spec) :chapters))
             (dolist (entry (split-org
                             (add-heading-ids (strip-org-title raw))))
               (destructuring-bind (etitle eslug eweight body) entry
                 (let ((indexp (string= eslug "_index")))
                   (emit (format nil "~A.org"
                                 (section-path section slug eslug))
                         (format-org-page
                          (if indexp title (or etitle eslug))
                          (if indexp (page-spec-weight spec) eweight)
                          source-tag
                          (rewrite-links body :org resolver)))))))
            ((eq fmt :org)
             (emit (format nil "~A.org" (section-path section slug))
                   (format-org-page
                    title (page-spec-weight spec) source-tag
                    (rewrite-links (add-heading-ids (strip-org-title raw))
                                   :org resolver))))
            (t
             (emit (format nil "~A.md" (section-path section slug))
                   (format-markdown-page
                    title (page-spec-weight spec) source-tag
                    (rewrite-links (strip-leading-h1 raw)
                                   :markdown resolver))))))))))
