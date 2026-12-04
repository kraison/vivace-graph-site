;;;; Checks over Hugo's generated HTML (plan Task 7).

(in-package #:vgsite)

(defun tsv-word (line)
  "The (word kind) entry for one TSV LINE, or NIL for its header row,
whose third column is \"match\".  Signals an error for an unknown kind."
  (let* ((columns (uiop:split-string line :separator '(#\Tab)))
         (kind (string-trim '(#\Space #\Return) (or (third columns) ""))))
    (cond ((string-equal kind "match") nil)
          ((string-equal kind "word") (list (first columns) :word))
          ((string-equal kind "segment") (list (first columns) :segment))
          (t (error "Unknown word kind: ~S" kind)))))

(defun load-words (pathnames)
  "Read PATHNAMES and return (word kind) lists with keyword kinds.
TSV files use columns one and three, skipping a header row; other files
hold one word per line.  Blank lines and # comments are skipped."
  (loop for path in pathnames append
    (with-open-file (stream path :external-format :utf-8)
      (loop for line = (read-line stream nil)
            while line
            for trimmed = (string-trim '(#\Space #\Tab #\Return) line)
            for entry = (cond ((or (zerop (length trimmed))
                                   (char= #\# (char trimmed 0)))
                               nil)
                              ((string-equal (pathname-type path) "tsv")
                               (tsv-word line))
                              (t (list trimmed :word)))
            when entry collect entry))))

(defun html-attributes (html names)
  "Return (name value) pairs for attributes in NAMES in HTML.
Names are lowercase; this reads generated tags, not malformed HTML."
  (let ((result '())
        (pattern
          (concatenate 'string
                       "(?is)\\s([a-z][a-z0-9:-]*)\\s*=\\s*"
                       "(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))")))
    (cl-ppcre:do-matches-as-strings (tag "<[A-Za-z][^>]*>" html)
      (cl-ppcre:do-register-groups (name double single bare)
          (pattern tag)
        (let ((name (string-downcase name)))
          (when (member name names :test #'string=)
            (push (list name (or double single bare)) result)))))
    (nreverse result)))

(defun url-path-part (url)
  "Return URL's path without its query or fragment.
For absolute URLs the authority is removed, too."
  (let* ((end (position-if (lambda (c) (find c "?#")) url))
         (path (subseq url 0 end)))
    (cl-ppcre:regex-replace "^(?:[a-zA-Z][a-zA-Z0-9+.-]*:)?//[^/]*"
                            path "")))

(defun bounded-word-p (word text segmentp)
  "Return whether WORD occurs in TEXT at the requested boundaries.
SEGMENTP uses path separators; callers must supply only a URL path."
  (cl-ppcre:scan
   (if segmentp
       (format nil "(?i)(?:^|[-_./])~A(?=$|[-_./])"
               (cl-ppcre:quote-meta-chars word))
       (format nil "(?i)(?<![a-z0-9])~A(?![a-z0-9])"
               (cl-ppcre:quote-meta-chars word)))
   text))

(defun site-base-path (site)
  "Return SITE's base URL path; the manifest requires a trailing slash."
  (url-path-part (site-base-url site)))

(defun url-host (url)
  "The lower-case host of absolute or scheme-relative URL, else NIL."
  (cl-ppcre:register-groups-bind (host)
      ("^(?:[a-zA-Z][a-zA-Z0-9+.-]*:)?//([^/?#:]+)" url)
    (string-downcase host)))

(defun third-party-resources (html site)
  "URLs HTML loads from a host other than SITE's: the src and srcset of
any tag, and the href of a stylesheet, icon or preload <link>."
  (let ((own (url-host (site-base-url site)))
        (urls '()))
    (dolist (attribute (html-attributes html '("src" "srcset")))
      (dolist (candidate (cl-ppcre:split "," (second attribute)))
        (let ((url (first (cl-ppcre:split "\\s+"
                                          (string-trim " " candidate)))))
          (when url (push url urls)))))
    (cl-ppcre:do-matches-as-strings
        (tag "(?i)<link\\s[^>]*\\brel=\"[^\"]*(?:stylesheet|icon|preload)[^>]*>"
         html)
      (dolist (attribute (html-attributes tag '("href")))
        (push (second attribute) urls)))
    (remove-if-not (lambda (url)
                     (let ((host (url-host url)))
                       (and host (string/= host own))))
                   (nreverse urls))))

(defun internal-url-path (url site)
  "Return an internal URL path and true, or NIL and NIL for external URLs.
A leading base path is removed before resolving against PUBLIC-DIR."
  (let ((base (site-base-url site))
        (base-path (site-base-path site)))
    (cond
      ((uiop:string-prefix-p base url)
       (values (url-path-part (subseq url (length base))) t))
      ((uiop:string-prefix-p "//" url) (values nil nil))
      ((uiop:string-prefix-p base-path url)
       (values (url-path-part (subseq url (length base-path))) t))
      ((or (uiop:string-prefix-p "/" url)
           (cl-ppcre:scan "^[a-zA-Z][a-zA-Z0-9+.-]*:" url))
       (values nil nil))
      (t (values (url-path-part url) t)))))

(defun decode-url-path (text)
  "Return TEXT with percent escapes decoded; invalid escapes stay literal.
This path decoder handles UTF-8 bytes, not form-encoded plus signs."
  (let ((bytes (make-array 0 :element-type '(unsigned-byte 8)
                            :adjustable t :fill-pointer 0)))
    (loop for i from 0 below (length text)
          for char = (char text i)
          do (if (and (char= char #\%) (< (+ i 2) (length text))
                      (digit-char-p (char text (1+ i)) 16)
                      (digit-char-p (char text (+ i 2)) 16))
                 (progn
                   (vector-push-extend
                    (parse-integer text :start (1+ i) :end (+ i 3)
                                        :radix 16)
                    bytes)
                   (incf i 2))
                 (loop for byte across
                       (sb-ext:string-to-octets (string char)
                                                :external-format :utf-8)
                       do (vector-push-extend byte bytes))))
    ;; An escape that is not UTF-8 (%E9) is a link to report, not a
    ;; reason to stop: decode it as U+FFFD.
    (sb-ext:octets-to-string bytes :external-format
                             '(:utf-8 :replacement #\Replacement_Character))))

(defun resolve-site-path (public-dir page path)
  "Resolve PATH from PAGE under PUBLIC-DIR and return a file or NIL.
Traversal above PUBLIC-DIR is rejected, even if that file exists."
  (let* ((relative (enough-namestring page public-dir))
         (parts (butlast (uiop:split-string relative :separator "/"))))
    (dolist (part (uiop:split-string (decode-url-path path)
                                   :separator "/"))
      (cond ((member part '("" ".") :test #'string=))
            ((string= part "..")
             (unless parts (return-from resolve-site-path nil))
             (setf parts (butlast parts)))
            (t (setf parts (append parts (list part))))))
    (let* ((name (format nil "~{~A~^/~}" parts))
           (target (merge-pathnames name public-dir)))
      (or (uiop:file-exists-p target)
          (uiop:file-exists-p
           (merge-pathnames "index.html"
                            (uiop:ensure-directory-pathname target)))))))

(defun check-site (public-dir site &key words strict)
  "Check HTML and JSON under PUBLIC-DIR and return PAGE: reason problem
strings.  JSON gets the word and, when STRICT, file URL checks only.
WORDS must be loaded (word kind) entries, not word-list pathnames."
  (let ((root (uiop:ensure-directory-pathname
               (uiop:ensure-absolute-pathname public-dir)))
        (problems '()))
    (labels
        ((problem (page control &rest args)
           (push (format nil "~A: ~A" (enough-namestring page root)
                         (apply #'format nil control args))
                 problems))
         (check-words (page text urls)
           ;; A :segment word counts only in a URL's path.
           (dolist (entry words)
             (destructuring-bind (word kind) entry
               (when (if (eq kind :segment)
                         (some (lambda (url)
                                 (bounded-word-p word (url-path-part url) t))
                               urls)
                         (bounded-word-p word text nil))
                 (problem page "forbidden ~A: ~A" kind word)))))
         (check-file-urls (page text)
           ;; A local-source build's clone URLs name a home folder (#4).
           (when (and strict (search "file://" text))
             (problem page "local file URL: built from a local-source ~
                            manifest; publish a build from its own URLs")))
         (check-json (file)
           ;; The search index: page text, and pages' "url" values.
           (let ((text (uiop:read-file-string file :external-format :utf-8)))
             (check-words file text
                          (cl-ppcre:all-matches-as-strings
                           "(?<=\"url\":\")[^\"]*" text))
             (check-file-urls file text)))
         (check-page (page)
           (let* ((html (uiop:read-file-string page))
                  (links (html-attributes html '("href" "src"))))
             (check-words page html (mapcar #'second links))
             (check-file-urls page html)
             ;; A page loads nothing from another origin (theme plan).
             (dolist (url (third-party-resources html site))
               (problem page "third-party resource: ~A" url))
             ;; Markdown dropped text it read as an HTML tag.
             (when (search "<!-- raw HTML omitted -->" html)
               (problem page "raw HTML omitted: text read as a tag ~
                              was dropped; quote it as code at its source"))
             (dolist (link links)
               (destructuring-bind (name url) link
                 (when (string= name "href")
                   (cl-ppcre:register-groups-bind (repo)
                       ("(?i)^(?:https?:)?//github\\.com/kraison/([^/?#]+)"
                        url)
                     (unless (member repo (site-public-repos site)
                                     :test #'string-equal)
                       (problem page "private repository ~A: ~A" repo url))))
                 (multiple-value-bind (path internalp)
                     (internal-url-path url site)
                   (when internalp
                     ;; Base paths resolve at the root, relative paths at PAGE.
                     (let* ((rooted (or (uiop:string-prefix-p
                                         (site-base-url site) url)
                                        (uiop:string-prefix-p
                                         (site-base-path site) url)))
                            (target
                              (if (zerop (length path))
                                  (if rooted (merge-pathnames
                                              "index.html" root) page)
                                  (resolve-site-path
                                   root (if rooted
                                            (merge-pathnames "index.html"
                                                             root)
                                            page)
                                   path)))
                            (hash (position #\# url))
                            (fragment (and hash (subseq url (1+ hash)))))
                       (cond
                         ((or (null target) (not (probe-file target)))
                          (problem page "broken link: ~A" url))
                         ((and fragment (plusp (length fragment))
                               (not (member
                                     (decode-url-path fragment)
                                     (html-attributes
                                      (uiop:read-file-string target) '("id"))
                                     :key #'second :test #'string=)))
                          (problem page "missing anchor: ~A" url))))))))))
         (walk (directory)
           (dolist (file (uiop:directory-files directory))
             (cond ((string-equal (pathname-type file) "html")
                    (check-page file))
                   ((string-equal (pathname-type file) "json")
                    (check-json file))))
           (dolist (subdir (uiop:subdirectories directory))
             (walk subdir))))
      (walk root))
    (nreverse problems)))
