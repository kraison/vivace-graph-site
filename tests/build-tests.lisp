;;;; The whole build, against two throwaway repositories (plan Task 8).
;;;; Needs Hugo on PATH.

(in-package #:vgsite-tests)

(def-suite build-tests :in vgsite-tests)
(in-suite build-tests)

(defun init-build-repo (dir files)
  "Make a git repository at DIR holding FILES, an alist of (path . text),
in one commit on main.  Returns its file:// URL."
  (ensure-directories-exist dir)
  (git-in dir "init" "-b" "main")
  (git-in dir "config" "user.name" "Test Author")
  (git-in dir "config" "user.email" "test@example.org")
  (git-in dir "config" "commit.gpgsign" "false")
  (loop for (path . text) in files
        do (write-repo-file dir path text))
  (git-in dir "add" ".")
  (git-in dir "commit" "-m" "Fixture")
  (concatenate 'string "file://" (uiop:native-namestring dir)))

(defun copy-site-dir (name root)
  "Copy this checkout's directory NAME into ROOT, if it exists."
  (let ((dir (asdf:system-relative-pathname
              :vgsite (concatenate 'string name "/"))))
    (when (uiop:directory-exists-p dir)
      ;; No trailing slash on the source: BSD cp -R would copy the
      ;; directory's contents, not the directory.
      (uiop:run-program
       (list "cp" "-R"
             (string-right-trim "/" (uiop:native-namestring dir))
             (uiop:native-namestring root))))))

(defun write-build-root (root alpha-url beta-url
                         &key broken pages manual folders files wiki)
  "Lay out a site at ROOT: this checkout's hugo.toml and theme, a home
page, PAGES (an alist of content path and text), and a manifest naming
ALPHA-URL and BETA-URL.  With BROKEN, the home page links to a page that
does not exist; with MANUAL, alpha's manual is split into docs/manual/;
with FOLDERS, alpha's tutorials/ and how-to/ globs are listed, in that
order. WIKI adds alpha's wiki template to the manifest.
FILES is an alist of root-relative path and text, written last."
  (ensure-directories-exist root)
  (uiop:copy-file (asdf:system-relative-pathname :vgsite "hugo.toml")
                  (merge-pathnames "hugo.toml" root))
  (dolist (name '("layouts" "assets" "static" "data" "guide"))
    (copy-site-dir name root))
  (write-repo-file root "content/_index.md"
                   (format nil "---~%title: \"Home\"~%---~%~%~A~%"
                           (if broken
                               "See [nothing](/vivace-graph/nowhere/)."
                               "Welcome.")))
  (loop for (path . text) in pages
        do (write-repo-file root (concatenate 'string "content/" path)
                            text))
  (loop for (path . text) in files
        do (write-repo-file root path text))
  (write-repo-file
   root "site.sexp"
   (format nil "(:base-url \"https://www.chatsubolabs.com/vivace-graph/\"
 :public-repos (\"alpha\" \"beta\" \"vivace-graph-site\")
 :repos ((:name \"alpha\" :url ~S :ref \"main\"
          :pages ((\"README.md\" :section \"libraries/alpha\"
                                 :slug \"_index\" :title \"alpha\")
                  (\"docs/a.md\" :section \"libraries/alpha\")~@[
                  ~A~])
          :changelog \"CHANGELOG.md\"~:[~;
          :wiki \"wiki/alpha/Home.md\"~]
          :api (:systems (\"alpha-sample\") :packages (\"ALPHA-SAMPLE\")))
         (:name \"beta\" :url ~S :ref \"main\"
          :pages ((\"README.md\" :section \"libraries/beta\"
                                 :slug \"_index\" :title \"beta\")))))"
           alpha-url
           (format nil "~@[~A~]~@[ ~A~]"
                   (and manual
                        (concatenate 'string
                                     "(\"docs/manual.org\" :section \"docs\""
                                     " :slug \"manual\" :split :chapters)"))
                   (and folders
                        (concatenate
                         'string
                         "(\"docs/tutorials/*.md\""
                         " :section \"libraries/alpha/tutorials\")"
                         " (\"docs/how-to/*.md\""
                         " :section \"libraries/alpha/how-to\")")))
           wiki beta-url)))

(defparameter *fixture-manual*
  (format nil "#+TITLE: The Manual~%#+AUTHOR: Ada Writer~%~%Preface.~%~%~
               * Part I: Basics~%~%** Chapter 1: Hello~%Hello body.~%~%~
               *** First steps~%Steps.~%~%*** Second steps~%More.~%~%~
               ** Chapter 2: World~%World body.~%~%~
               * Part II: More~%~%** Chapter 3: Again~%Again body.~%")
  "Alpha's manual: two parts, three chapters, by Ada Writer.")

(defmacro with-build-fixture ((root alpha beta cache
                               &key broken pages manual folders files wiki)
                              &body body)
  "Bind ROOT to a site root over two fixture repositories, whose
directories are ALPHA and BETA, and CACHE to an empty fetch cache.
BROKEN, PAGES, MANUAL, FOLDERS, FILES and WIKI pass to WRITE-BUILD-ROOT."
  (let ((tmp (gensym "TMP")))
    `(with-temp-dir (,tmp)
       (let* ((,root (merge-pathnames "site/" ,tmp))
              (,alpha (merge-pathnames "alpha/" ,tmp))
              (,beta (merge-pathnames "beta/" ,tmp))
              (,cache (merge-pathnames "cache/" ,tmp)))
         (write-build-root
          ,root
          (init-build-repo
           ,alpha
           `(("README.md" . ,(format nil "# alpha~%~%Read [a](docs/a.md).~%"))
             ("docs/a.md" . ,(format nil "# A~%~%Back to [b](../README.md).~%"))
             ("docs/manual.org" . ,*fixture-manual*)
             ("docs/tutorials/first.md" . ,(format nil "# First~%~%One.~%"))
             ("docs/how-to/fix.md" . ,(format nil "# Fix~%~%Two.~%"))
             ("CHANGELOG.md"
              . ,(format nil "# Changelog~%~%## [Unreleased]~%~%- New.~%"))
             ;; A system for the API reference's child image to load.
             ("alpha-sample.asd"
              . "(defsystem \"alpha-sample\" :components ((:file \"sample\")))
")
             ("sample.lisp"
              . "(defpackage #:alpha-sample (:use #:cl) (:export #:greet))
(in-package #:alpha-sample)
(defun greet (name) \"Return a greeting for NAME.\" (list :hello name))
")))
          (init-build-repo
           ,beta
           `(("README.md" . ,(format nil "# beta~%~%Hello.~%"))))
          :broken ,broken :pages ,pages :manual ,manual
          :folders ,folders :files ,files :wiki ,wiki)
         ,@body))))

(defun public-file (root path)
  "The pathname of PATH under ROOT's public/ directory."
  (merge-pathnames (concatenate 'string "public/" path) root))

(defun public-text (root path)
  "The text of PATH under ROOT's public/ directory."
  (uiop:read-file-string (public-file root path) :external-format :utf-8))

(defun tree-snapshot (dir)
  "A sorted list of (relative-path . contents) for every file under DIR."
  (let ((root (uiop:ensure-directory-pathname dir))
        (files '()))
    (labels ((walk (d)
               (dolist (f (uiop:directory-files d))
                 (push (cons (enough-namestring f root)
                             (uiop:read-file-string f))
                       files))
               (mapc #'walk (uiop:subdirectories d))))
      (walk root))
    (sort files #'string< :key #'car)))

(test build-produces-pages
  (with-build-fixture (root alpha beta cache)
    (let ((problems (vgsite:build :root root :cache cache :words nil)))
      (is (null problems))
      (is-true (probe-file (public-file root "libraries/alpha/index.html")))
      (is-true (probe-file (public-file root "libraries/alpha/a/index.html")))
      (is-true (probe-file (public-file root "libraries/beta/index.html")))
      (is-true (probe-file
                (public-file root "news/releases/alpha/index.html")))
      ;; The API reference, from alpha's system loaded in a child SBCL.
      (let ((api (public-file root "api/alpha-sample/index.html")))
        (is-true (probe-file api))
        (is (search "Return a greeting for NAME."
                    (uiop:read-file-string api)))))))

(test build-records-shas
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((info (uiop:read-file-string
                 (merge-pathnames "build/build-info.sexp" root))))
      (is (search (git-in alpha "rev-parse" "HEAD") info))
      (is (search (git-in beta "rev-parse" "HEAD") info)))))

(test build-is-deterministic
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((first (tree-snapshot (merge-pathnames "public/" root))))
      (vgsite:build :root root :cache cache :words nil)
      (let ((second (tree-snapshot (merge-pathnames "public/" root))))
        (is (plusp (length first)))
        (is (equal first second))))))

(test build-fails-on-a-problem
  (with-build-fixture (root alpha beta cache :broken t)
    (let ((problems (vgsite:build :root root :cache cache :words nil)))
      (is (some (lambda (p) (search "broken link" p)) problems)))))

(test build-writes-wiki-home
  (with-build-fixture (root alpha beta cache :wiki t
                       :files '(("wiki/alpha/Home.md"
                                 . "[{{version}}]({{site}}) {{tag}} {{repo}}")))
    (is (null (vgsite:build :root root :cache cache :words nil)))
    (let ((text (uiop:read-file-string
                 (merge-pathnames "build/wiki/alpha/Home.md" root)
                 :external-format :utf-8)))
      (is (string= (format nil "[main](~A) main file://~A"
                           "https://www.chatsubolabs.com/vivace-graph/"
                           (uiop:native-namestring alpha))
                   text)))))

(test build-reports-broken-wiki-link
  (with-build-fixture (root alpha beta cache :wiki t
                       :files '(("wiki/alpha/Home.md"
                                 . "[Missing]({{site}}nowhere/)")))
    (let ((problems (vgsite:build :root root :cache cache :words nil)))
      (is (equal (list (concatenate
                        'string "build/wiki/alpha/Home.md: no page for "
                        "https://www.chatsubolabs.com/vivace-graph/nowhere/"))
                 problems)))))

(test strict-build-needs-a-word-list
  (with-build-fixture (root alpha beta cache)
    (let ((problems (vgsite:build :root root :cache cache :words nil
                                  :strict t)))
      (is (some (lambda (p) (search "VGSITE_WORDS" p)) problems)))))

;;; The theme's frame (theme plan, Task 1).

(defun site-nav (html)
  "The inside of HTML's <nav class=\"main\">, or \"\" when it has none."
  (let ((groups (nth-value 1 (cl-ppcre:scan-to-strings
                              "(?s)<nav class=\"main\"[^>]*>(.*?)</nav>"
                              html))))
    (if groups (aref groups 0) "")))

(test home-has-the-frame
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let* ((home (public-text root "index.html"))
           (nav (site-nav home)))
      (is (search "<a class=\"mark\"" home))
      (is (search ">VivaceGraph</a>" home))
      (dolist (label '("Libraries" "API" "News"))
        (is (search (format nil ">~A</a>" label) nav)))
      (is (cl-ppcre:scan "<button[^>]* data-theme-switch" home))
      (is (search (concatenate 'string "from <a href="
                               "\"https://www.chatsubolabs.com/\">"
                               "Chatsubo Labs</a>")
                  home)))))

(test footer-names-the-shas
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((home (public-text root "index.html")))
      (loop for (name dir) in (list (list "alpha" alpha) (list "beta" beta))
            do (is (search (format nil "~A ~A" name
                                   (subseq (git-in dir "rev-parse" "HEAD")
                                           0 7))
                           home))))))

(test wordmark-font-is-same-origin
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (is (search "url(\"/wp-content/uploads/fonts/NEUROPOL.ttf\")"
                (public-text root "index.html")))
    (is (null (directory (merge-pathnames "public/**/*.ttf" root))))))

(test build-ignores-an-exported-hugo-environment
  ;; HUGO_ENVIRONMENT=development in the shell must not publish the
  ;; preview's copy of the font (config/development/; #5).
  (with-build-fixture (root alpha beta cache
                       :files '(("config/development/hugo.toml"
                                 . "[params]
  wordmarkFont = \"dev-fonts/NEUROPOL.ttf\"
")))
    (let ((saved (uiop:getenv "HUGO_ENVIRONMENT")))
      (unwind-protect
           (progn
             (setf (uiop:getenv "HUGO_ENVIRONMENT") "development")
             (vgsite:build :root root :cache cache :words nil))
        (setf (uiop:getenv "HUGO_ENVIRONMENT") (or saved ""))))
    (let ((home (public-text root "index.html")))
      (is (search "/wp-content/uploads/fonts/NEUROPOL.ttf" home))
      (is (null (search "dev-fonts" home))))))

(defparameter *try-page*
  (format nil "---~%title: \"Try it\"~%---~%")
  "A Try it page's front matter, for the nav tests.")

(test nav-links-only-pages-that-exist
  (with-build-fixture (root alpha beta cache
                       :pages `(("try/_index.md" . ,*try-page*)))
    (vgsite:build :root root :cache cache :words nil)
    (let ((nav (site-nav (public-text root "index.html"))))
      (is (search ">Try it</a>" nav))
      (is-false (search ">Concepts</a>" nav))
      (is-false (search ">Docs</a>" nav)))))

;;; Highlighting runs after Hugo (theme plan, Task 4).

(defparameter *lisp-pages*
  (list (cons "code/md.md"
              (format nil "---~%title: \"M\"~%---~%~%```lisp~%~
                           (defun f (x) :k)~%```~%"))
        (cons "code/org.org"
              (format nil "#+TITLE: O~%~%#+begin_src lisp~%~
                           (defun g (y) :k)~%#+end_src~%")))
  "A Markdown page and an Org page, each with one Lisp block.")

(test build-highlights-lisp
  (with-build-fixture (root alpha beta cache :pages *lisp-pages*)
    (is (null (vgsite:build :root root :cache cache :words nil)))
    (let ((md (public-text root "code/md/index.html"))
          (org (public-text root "code/org/index.html")))
      (is (search "(<span class=\"hl-d\">defun</span> f" md))
      (is (search "(<span class=\"hl-d\">defun</span> g" org))
      (is-false (search "style=" org)))))

;;; The home page (theme plan, Task 2).

(defun html-section (html class)
  "The inside of HTML's first element whose class attribute is CLASS,
up to its closing tag of the same name; \"\" when there is none."
  (let ((groups (nth-value
                 1 (cl-ppcre:scan-to-strings
                    (format nil "(?s)<(\\w+) class=\"~A\"[^>]*>(.*?)</\\1>"
                            class)
                    html))))
    (if groups (aref groups 1) "")))

(test home-has-the-loop
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((home (public-text root "index.html")))
      (is (= 5 (cl-ppcre:count-matches "<li class=\"step\">" home)))
      (is (search "class=\"return\"" home))
      ;; The loop's rule goes through the highlighter.
      (is (search "(<span class=\"hl-d\">&lt;-</span>" home)))))

(test home-does-has-a-heading
  ;; The block's h3s need an h2 of their own, or they read as part of
  ;; the loop (#5).  It is hidden, so the look is unchanged.
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (is (cl-ppcre:scan
         (concatenate 'string
                      "<section class=\"does\" aria-labelledby=\"does-title\">"
                      "\\s*<h2 id=\"does-title\" class=\"visually-hidden\">"
                      "What the engine does</h2>")
         (public-text root "index.html")))))

(test home-lists-libraries
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((libs (html-section (public-text root "index.html") "libs")))
      (is (search ">alpha</a>" libs))
      (is (search ">beta</a>" libs)))))

(test home-ways-only-to-pages-that-exist
  (with-build-fixture (root alpha beta cache
                       :pages `(("try/_index.md" . ,*try-page*)))
    (vgsite:build :root root :cache cache :words nil)
    (let ((ways (html-section (public-text root "index.html") "ways")))
      (is (search "Try it</h2>" ways))
      (is-false (search "Concepts</h2>" ways)))))

;;; Docs pages (theme plan, Task 3).

(defun chapter-2 (root)
  "The text of the fixture manual's second chapter page."
  (public-text root "docs/manual/chapter-2-world/index.html"))

(test chapter-has-the-sidebar
  (with-build-fixture (root alpha beta cache :manual t)
    (is (null (vgsite:build :root root :cache cache :words nil)))
    (let* ((side (html-section (chapter-2 root) "side"))
           (order (mapcar (lambda (s) (search s side))
                          '("Basics" ">Hello<" "World<" "More" ">Again<"))))
      ;; Every name present, parts before their chapters, in order.
      (is (and (every #'identity order) (apply #'< order)))
      (is (cl-ppcre:scan "aria-current=\"page\"[^>]*>(?:<[^>]+>)*World<"
                         side)))))

(test chapter-has-crumbs-and-part
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (let ((page (chapter-2 root)))
      (is (search ">The Manual</a>" (html-section page "crumbs")))
      (is (search "Part I: Basics" (html-section page "part"))))))

(test chapter-links-prev-and-next
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (let ((links (html-section (chapter-2 root) "prevnext")))
      (is (search "/vivace-graph/docs/manual/chapter-1-hello/" links))
      (is (search "/vivace-graph/docs/manual/chapter-3-again/" links)))))

(test manual-front-page-links-next
  ;; A section's front page leads on to its first page (#5).
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (let ((links (html-section (public-text root "docs/manual/index.html")
                               "prevnext")))
      (is (search "/vivace-graph/docs/manual/chapter-1-hello/" links)))))

(test source-links-to-github
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (let ((sha (git-in alpha "rev-parse" "HEAD")))
      (is (search (format nil "https://github.com/kraison/alpha/blob/~A/~
                               docs/a.md" sha)
                  (public-text root "libraries/alpha/a/index.html")))
      (is (search (format nil "https://github.com/kraison/alpha/blob/~A/~
                               docs/manual.org" sha)
                  (chapter-2 root))))))

(test manual-credits-its-author
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    ;; Others wrote later chapters (the manual's preface), so "originally".
    (is (search "originally written by Ada Writer"
                (html-section (chapter-2 root) "source")))))

;;; Search (theme plan, Task 5).

(test library-folders-keep-manifest-order
  ;; tutorials/ is listed before how-to/, so it reads first, though
  ;; how-to sorts first alphabetically (#5).
  (with-build-fixture (root alpha beta cache :folders t)
    (vgsite:build :root root :cache cache :words nil)
    (let* ((html (public-text root "libraries/alpha/index.html"))
           (first (search "/vivace-graph/libraries/alpha/tutorials/first/"
                          html))
           (fix (search "/vivace-graph/libraries/alpha/how-to/fix/" html)))
      (is (and first fix (< first fix))))))

(defun built-page-urls (root)
  "The URL of every page under ROOT's public/, from its index.html files."
  (let ((public (merge-pathnames "public/" root))
        (urls '()))
    (labels ((walk (dir)
               (when (probe-file (merge-pathnames "index.html" dir))
                 (push (concatenate 'string "/vivace-graph/"
                                    (enough-namestring dir public))
                       urls))
               (mapc #'walk (uiop:subdirectories dir))))
      (walk public))
    (sort urls #'string<)))

(test search-index-lists-pages
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (let* ((index (public-text root "index.json"))
           ;; Pages only: a heading's entry has a #fragment.
           (urls (sort (remove-if (lambda (url) (find #\# url))
                                  (cl-ppcre:all-matches-as-strings
                                   "(?<=\"url\":\")[^\"]*" index))
                       #'string<)))
      (is (< 10 (length urls)))
      (is (equal (built-page-urls root) urls))
      ;; A word only in a page's body is in the index.
      (is (search "World body." index)))))

;;; API, release notes and news (theme plan, Task 6).

(test api-index-lists-packages
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((list (html-section (public-text root "api/index.html")
                              "packages")))
      (is (search "/vivace-graph/api/alpha-sample/" list))
      (is (cl-ppcre:scan "1 of 1 exported symbols? ha(?:s|ve) a docstring"
                         list)))
    ;; Each library's packages under its name (#5).
    (is (cl-ppcre:scan "<h2[^>]*>alpha</h2>\\s*<dl class=\"packages\">"
                       (public-text root "api/index.html")))))

(test page-has-inline-contents-under-its-title
  ;; Below the width where the margin box hides, a collapsed list under
  ;; the title takes its place; site.js fills and shows it (#5).
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (is (cl-ppcre:scan
         (concatenate 'string
                      "(?s)<h1>[^<]*</h1>\\s*<nav class=\"toc-inline\" "
                      "aria-label=\"On this page\" data-toc-inline hidden>")
         (chapter-2 root)))))

(test api-page-has-a-filter-not-contents
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (let ((page (public-text root "api/alpha-sample/index.html")))
      (is (cl-ppcre:scan "<input[^>]* data-filter" page))
      (is-false (search "data-toc" page)))))

(test news-lists-release-notes
  (with-build-fixture (root alpha beta cache)
    (vgsite:build :root root :cache cache :words nil)
    (is (search "/vivace-graph/news/releases/alpha/"
                (html-section (public-text root "news/index.html")
                              "news")))))

(test search-index-lists-headings
  ;; A page's text is cut to 400 words, so each heading with an id has
  ;; an entry of its own (final review).
  (with-build-fixture (root alpha beta cache :manual t)
    (vgsite:build :root root :cache cache :words nil)
    (let ((index (public-text root "index.json")))
      (is (search (concatenate
                   'string "\"title\":\"First steps\","
                   "\"url\":\"/vivace-graph/docs/manual/chapter-1-hello/"
                   "#first-steps\"")
                  index))
      ;; An empty text is left out, not written (#5).
      (is (null (search "\"text\":\"\"" index))))))

;;; The guide's shortcodes (written-pages plan, Tasks 1 and 2).

(defparameter *demo-guide*
  (list (cons "guide/demo.lisp"
              (format nil ";;; step: one~%(list 1)~%~%~
                           ;;; step: two~%(string-upcase \"<b>\")~%~%~
                           ;;; step: three~%(list 3)~%"))
        (cons "guide/demo.lisp.expected"
              (format nil ";;; step: one~%(1)~%;;; step: two~%~
                           \"<B>\"~%;;; step: three~%(3)~%")))
  "A guide script with three steps and its expected output.")

(defun demo-pages (shortcode)
  "A PAGES alist of one page, demo.md, holding SHORTCODE."
  (list (cons "demo.md"
              (format nil "---~%title: \"Demo\"~%---~%~%~A~%" shortcode))))

(test guide-region-renders
  (with-build-fixture (root alpha beta cache
                       :files *demo-guide*
                       :pages (demo-pages
                               "{{< guide \"demo.lisp\" \"two\" >}}"))
    (is (null (vgsite:build :root root :cache cache :words nil)))
    (let ((page (public-text root "demo/index.html")))
      (is (search "string-upcase" page))
      (is (search "&lt;b&gt;" page))
      (is-false (search "(list 1)" page))
      (is-false (search "(list 3)" page))
      (is-false (search "step:" page)))))

(test guide-output-renders
  (with-build-fixture (root alpha beta cache
                       :files *demo-guide*
                       :pages (demo-pages
                               (concatenate
                                'string "{{< guide-output "
                                "\"demo.lisp\" \"two\" >}}")))
    (vgsite:build :root root :cache cache :words nil)
    (let ((output (html-section (public-text root "demo/index.html")
                                "output")))
      (is (search "<p class=\"output-label\">Result</p>" output))
      (is (search "&#34;&lt;B&gt;&#34;" output))
      (is-false (search "(3)" output)))))

(test guide-missing-region-fails-the-build
  (with-build-fixture (root alpha beta cache
                       :files *demo-guide*
                       :pages (demo-pages
                               "{{< guide \"demo.lisp\" \"nine\" >}}"))
    (signals build-error
      (vgsite:build :root root :cache cache :words nil))))

(test clones-shortcode-renders-the-build
  (with-build-fixture (root alpha beta cache
                       :files `(("guide/repos.txt"
                                 . ,(format nil "alpha~%")))
                       :pages (demo-pages "{{< clones >}}"))
    (vgsite:build :root root :cache cache :words nil)
    (let ((page (public-text root "demo/index.html")))
      (is (search (git-in alpha "rev-parse" "HEAD") page))
      (is (search (concatenate 'string "file://"
                               (uiop:native-namestring alpha))
                  page))
      (is-false (search (git-in beta "rev-parse" "HEAD") page)))))

(defparameter *demo-figure*
  (concatenate 'string "<svg viewBox=\"0 0 10 10\">"
               "<circle class=\"fg-now\" r=\"4\"/></svg>")
  "A figure for the figure-svg test.")

(test figure-svg-inlines-the-figure
  ;; Inline, so the figure's classes follow the site's light and dark
  ;; tokens (written-pages plan, Task 10).
  (with-build-fixture (root alpha beta cache
                       :files `(("figures/demo.svg" . ,*demo-figure*))
                       :pages (demo-pages
                               (concatenate
                                'string "{{< figure-svg name=\"demo\" "
                                "caption=\"A dot.\" >}}")))
    (vgsite:build :root root :cache cache :words nil)
    (let ((figure (html-section (public-text root "demo/index.html")
                                "concept")))
      (is (search "<circle class=\"fg-now\"" figure))
      (is (search "<figcaption>A dot.</figcaption>" figure)))))
