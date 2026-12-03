;;;; The guide's pins (written-pages plan, Task 1).

(in-package #:vgsite-tests)

(def-suite pins-tests :in vgsite-tests)
(in-suite pins-tests)

(defun rev-parse-head (dir)
  "Return the 40-hex HEAD commit SHA in git repository DIR."
  (string-trim '(#\Newline #\Return #\Space)
               (git-in dir "rev-parse" "HEAD")))

(test pins-resolve-branch-refs
  (with-temp-dir (dir)
    (let* ((a-dir (merge-pathnames "alpha/" dir))
           (b-dir (merge-pathnames "beta/" dir))
           (a-url (init-build-repo a-dir '(("README.md" . "Alpha"))))
           (b-url (init-build-repo b-dir '(("README.md" . "Beta"))))
           (a-sha (rev-parse-head a-dir))
           (b-sha (rev-parse-head b-dir))
           (manifest-text
             (format nil "(:base-url \"https://example.org/\"
 :repos ((:name \"alpha\" :url ~S :ref \"main\")
         (:name \"beta\" :url ~S :ref \"main\")))"
                     a-url b-url)))
      (with-temp-file (manifest manifest-text)
        (let ((pins (manifest-pins (read-manifest manifest))))
          (is (equal (list (list "alpha" a-url a-sha)
                           (list "beta" b-url b-sha))
                     pins)))))))

(test pins-resolve-a-tag
  (with-temp-dir (dir)
    (let* ((a-dir (merge-pathnames "alpha/" dir))
           (a-url (init-build-repo a-dir '(("README.md" . "Alpha"))))
           (a-sha (rev-parse-head a-dir)))
      (git-in a-dir "tag" "-a" "v1" "-m" "Release 1")
      (let ((manifest-text
              (format nil "(:base-url \"https://example.org/\"
 :repos ((:name \"alpha\" :url ~S :ref \"v1\")))"
                      a-url)))
        (with-temp-file (manifest manifest-text)
          (let ((pins (manifest-pins (read-manifest manifest))))
            (is (equal (list (list "alpha" a-url a-sha))
                       pins))))))))

(test pins-pass-a-sha-through
  (let* ((sha "0123456789abcdef0123456789abcdef01234567")
         (manifest-text
           (format nil "(:base-url \"https://example.org/\"
 :repos ((:name \"alpha\" :url \"file:///nonexistent/\" :ref ~S)))"
                   sha)))
    (with-temp-file (manifest manifest-text)
      (let ((pins (manifest-pins (read-manifest manifest))))
        (is (equal (list (list "alpha" "file:///nonexistent/" sha))
                   pins))))))

(test pins-unknown-ref-is-an-error
  (with-temp-dir (dir)
    (let* ((a-dir (merge-pathnames "alpha/" dir))
           (a-url (init-build-repo a-dir '(("README.md" . "Alpha"))))
           (manifest-text
             (format nil "(:base-url \"https://example.org/\"
 :repos ((:name \"alpha\" :url ~S :ref \"no-such-branch\")))"
                     a-url)))
      (with-temp-file (manifest manifest-text)
        (let ((site (read-manifest manifest)))
          (handler-case
              (progn
                (manifest-pins site)
                (fail "Expected pins-error to be signalled."))
            (pins-error (e)
              (is (search "alpha" (princ-to-string e))))))))))

(test pins-line-format
  (let ((out (with-output-to-string (s)
               (write-pins '(("alpha" "file:///a" "0123")) s))))
    (is (string= (format nil "alpha file:///a 0123~%") out))))

(test build-json-has-urls
  (with-temp-dir (dir)
    (let* ((path (merge-pathnames "build.json" dir))
           (repo (vgsite::make-repo :name "alpha"
                                    :url "file:///a"
                                    :ref "main")))
      (vgsite::write-build-json path (list (list repo "abc")))
      (let ((text (uiop:read-file-string path)))
        (is (search (concatenate
                     'string
                     "{\"name\": \"alpha\", \"url\": \"file:///a\", "
                     "\"ref\": \"main\", \"sha\": \"abc\"}")
                    text))))))

(test pins-sh-reads-build-json
  (with-temp-dir (dir)
    (let* ((path (merge-pathnames "build.json" dir))
           (alpha (vgsite::make-repo :name "alpha"
                                     :url "file:///a"
                                     :ref "main"))
           (beta (vgsite::make-repo :name "beta"
                                    :url "file:///b"
                                    :ref "v1"))
           (script (uiop:native-namestring
                    (asdf:system-relative-pathname
                     :vgsite "scripts/pins.sh"))))
      (vgsite::write-build-json path (list (list alpha "abc")
                                           (list beta "def")))
      (let ((out (uiop:run-program
                  (list script (uiop:native-namestring path))
                  :output :string)))
        (is (string= (format nil "alpha file:///a abc~%beta file:///b def~%")
                     out))))))
