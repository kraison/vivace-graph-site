;;;; Checking the generated site (plan Task 7).

(in-package #:vgsite-tests)

(def-suite checks-tests :in vgsite-tests)
(in-suite checks-tests)

(defun checked-fixture (name &optional words strict)
  "Check fixture NAME and return its problems; WORDS are already loaded."
  (with-temp-file (manifest
                   "(:base-url \"https://example.org/site/\"
                     :public-repos (\"lib\"))")
    (check-site
     (asdf:system-relative-pathname
      :vgsite (format nil "tests/fixtures/public-~A/" name))
     (read-manifest manifest) :words words :strict strict)))

(test clean-site-has-no-problems
  (is (null (checked-fixture "clean"))))

(test word-in-text-found
  (let ((problems (checked-fixture "word-text"
                                   '(("secretproj" :word)))))
    (is (= 1 (length problems)))
    (is (search "index.html:" (first problems)))
    (is (search "secretproj" (first problems)))))

(test word-in-url-found
  (is (= 1 (length (checked-fixture "word-url"
                                    '(("secretproj" :word)))))))

(test word-case-insensitive
  (is (= 1 (length (checked-fixture "word-case"
                                    '(("secretproj" :word)))))))

(test word-inside-longer-word-ignored
  (is (null (checked-fixture "word-longer"
                             '(("secretproj" :word))))))

(test segment-only-in-paths
  (is (null (checked-fixture "segment-clean"
                             '(("hostalpha" :segment)))))
  (is (= 1 (length (checked-fixture "segment-path"
                                    '(("hostalpha" :segment)))))))

(test private-repo-link-found
  (let ((problems (checked-fixture "private-repo")))
    (is (= 1 (length problems)))
    (is (search "secretproj" (first problems)))))

(test root-base-keeps-external-links-external
  (with-temp-file (manifest
                   "(:base-url \"https://example.org/\"
                     :public-repos (\"lib\"))")
    (is (null
         (check-site
          (asdf:system-relative-pathname
           :vgsite "tests/fixtures/public-word-url/")
          (read-manifest manifest))))))

(test broken-link-found
  (let ((problems (checked-fixture "broken-link")))
    (is (= 1 (length problems)))
    (is (search "absent/" (first problems)))))

(test missing-anchor-found
  (let ((problems (checked-fixture "missing-anchor")))
    (is (= 1 (length problems)))
    (is (search "missing" (first problems)))))

(test load-words-reads-tsv-and-txt
  (with-temp-file (txt (format nil "# Comment~%~%secretproj~%"))
    (with-temp-file (tsv (format nil
                                "# Comment~%~%hostalpha~Cunused~Csegment~%~
                                 secretother~Cunused~Cword~%"
                                #\Tab #\Tab #\Tab #\Tab)
                        :type "tsv")
      (is (equal '(("secretproj" :word) ("hostalpha" :segment)
                   ("secretother" :word))
                 (load-words (list txt tsv)))))))

(test load-words-skips-a-tsv-header
  ;; Infra's host-aliases.tsv opens with "host alias match what".
  (with-temp-file (tsv (format nil "host~Calias~Cmatch~Cwhat~%~
                                    hostalpha~C-~Cword~Ca host~%"
                               #\Tab #\Tab #\Tab #\Tab #\Tab #\Tab)
                       :type "tsv")
    (is (equal '(("hostalpha" :word)) (load-words (list tsv))))))

(test bad-escape-is-a-problem
  ;; %E9 and %FF are not UTF-8: a problem to report, not a crash.
  (let ((problems (checked-fixture "bad-escape")))
    (is (some (lambda (p) (search "broken link" p)) problems))
    (is (some (lambda (p) (search "missing anchor" p)) problems))))

(test word-check-reads-the-index
  ;; The search index (theme plan, Task 5) holds page text too.
  (let ((problems (checked-fixture "word-index" '(("secretproj" :word)))))
    (is (= 1 (length problems)))
    (is (search "index.json:" (first problems)))))

(test segment-word-in-an-index-url-found
  ;; The index's "url" values are paths: a segment word there counts,
  ;; and the same word in its text does not.  The fixture is written
  ;; as Hugo writes the index, with no space after the colon.
  (let ((problems (checked-fixture "segment-index"
                                   '(("hostalpha" :segment)))))
    (is (= 1 (length problems)))
    (is (search "index.json:" (first problems)))))

(test third-party-resource-found
  ;; A page must not load anything from another origin (theme plan,
  ;; global constraints); a link to one is fine.
  (let ((problems (checked-fixture "third-party")))
    (is (= 2 (length problems)))
    (is (every (lambda (p) (search "third-party resource" p)) problems))
    (is (some (lambda (p) (search "img.shields.io" p)) problems))
    (is (some (lambda (p) (search "cdn.example.net" p)) problems))))

(test dropped-raw-html-found
  ;; Markdown dropped text it took for an HTML tag, such as <goal> in
  ;; prose: the page reads wrong, so it is a problem (final pass, #3).
  (let ((problems (checked-fixture "raw-html")))
    (is (= 1 (length problems)))
    (is (search "raw HTML" (first problems)))))

(test file-url-refused-when-strict
  ;; A build from a local-source manifest puts file:// clone URLs, with
  ;; a local home folder, on the Try it pages (site#4).
  (let ((problems (checked-fixture "file-url" nil t)))
    (is (= 2 (length problems)))
    (is (every (lambda (p) (search "local file URL" p)) problems))
    (is (some (lambda (p) (search "index.html:" p)) problems))
    (is (some (lambda (p) (search "index.json:" p)) problems))))

(test file-url-allowed-when-not-strict
  ;; While developing, a local-source build is the point.
  (is (null (checked-fixture "file-url"))))
