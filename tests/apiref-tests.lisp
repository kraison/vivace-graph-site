;;;; The API reference generator (plan Task 6).

(in-package #:vgsite-tests)

(def-suite apiref-tests :in vgsite-tests)
(in-suite apiref-tests)

(defun make-apiref-temp-dir ()
  "Create a fresh temporary directory and return its pathname."
  (let ((dir (uiop:ensure-directory-pathname
              (merge-pathnames
               (format nil "vgsite-apiref-~D-~D/"
                       (get-universal-time) (random 1000000))
               (uiop:temporary-directory)))))
    (ensure-directories-exist dir)
    dir))

(defun delete-temp-dir (dir)
  "Delete DIR and everything under it, ignoring errors."
  (ignore-errors
    (uiop:delete-directory-tree dir :validate t
                                :if-does-not-exist :ignore)))

(defun fixtures-root ()
  "The directory holding the test fixture systems."
  (asdf:system-relative-pathname "vgsite" "tests/fixtures/"))

(defun make-apiref-repo (&optional (systems '("apiref-sample")))
  "A REPO whose API points at the fixture system."
  (vgsite::make-repo :name "apiref-sample"
             :url "https://example.org/apiref-sample"
             :ref "fixture"
             :api (list :systems systems
                        :packages '("APIREF-SAMPLE"))))

(defmacro with-generated-api ((files) &body body)
  "Bind FILES to generate-api's result, in a fresh temporary out dir."
  (let ((out (gensym "OUT")))
    `(let ((,out (make-apiref-temp-dir)))
       (unwind-protect
            (let ((,files (generate-api (make-apiref-repo)
                                        (fixtures-root) ,out)))
              ,@body)
         (delete-temp-dir ,out)))))

(defun page-section (page name)
  "Return PAGE's text from the heading NAME to the next heading."
  (let ((start (search (format nil "### `~(~A~)`" name) page)))
    (when start
      (let ((end (search "### " page :start2 (+ start 4))))
        (subseq page start (or end (length page)))))))

(defun after-code-block (text)
  "Return TEXT after its second code fence, or NIL."
  (let* ((first (search "```" text))
         (second (and first (search "```" text :start2 (+ first 3)))))
    (and second (subseq text (+ second 3)))))

(test writes-one-page-per-package
  (with-generated-api (files)
    (is (= 1 (length files)))
    (is (string= "apiref-sample.md" (file-namestring (first files))))
    (is (probe-file (first files)))))

(test counts-documented
  (with-generated-api (files)
    (let ((page (uiop:read-file-string (first files))))
      (is (search "6 of 7 exported symbols have a docstring." page)))))

(test lambda-lists-shown
  (with-generated-api (files)
    (let* ((page (uiop:read-file-string (first files)))
           (section (page-section page "DOCUMENTED-FUNCTION")))
      (is (search "&KEY" section :test #'char-equal)))))

(test undocumented-has-arglist-only
  (with-generated-api (files)
    (let* ((page (uiop:read-file-string (first files)))
           (section (page-section page "UNDOCUMENTED-FUNCTION"))
           (rest (after-code-block section)))
      (is (search "```lisp" section))
      (is (search "(undocumented-function x)" section))
      (is (string= ""
                   (string-trim '(#\Space #\Tab #\Newline #\Return)
                                rest))))))

(test kinds-named
  (with-generated-api (files)
    (let ((page (uiop:read-file-string (first files))))
      (is (search "macro" page))
      (is (search "generic function" page))
      (is (search "class" page))
      (is (search "variable" page)))))

(test names-in-code-font
  ;; A bare *DOCUMENTED-VARIABLE* heading would render as emphasis.
  (with-generated-api (files)
    (let ((page (uiop:read-file-string (first files))))
      (is (search "### `*documented-variable*`" page))
      (is (search "(documented-function x &key y)" page))
      (is (null (search "### DOCUMENTED" page))))))

(test docstring-escaped
  (with-generated-api (files)
    (let ((page (uiop:read-file-string (first files))))
      (is (search "\\*x\\*" page))
      (is (search "&lt;y&gt;" page))
      (is (search "&amp;" page))
      (is (search "#z" page))
      ;; A # in the middle of a line is left alone.
      (is (null (search "\\#z" page))))))

(test page-front-matter-names-the-library
  ;; Titles are lower case everywhere, and weights start where the build
  ;; says, so each library's packages sort together (#5).
  (let ((out (make-apiref-temp-dir)))
    (unwind-protect
         (let* ((files (generate-api (make-apiref-repo) (fixtures-root) out
                                     :first-weight 201))
                (page (uiop:read-file-string (first files))))
           (is (search "title: \"apiref-sample\"" page))
           (is (search "weight: 201" page))
           (is (search "library: \"apiref-sample\"" page)))
      (delete-temp-dir out))))

(test child-failure-signals
  (let ((out (make-apiref-temp-dir)))
    (unwind-protect
         (signals apiref-error
           (generate-api (make-apiref-repo '("no-such-system"))
                         (fixtures-root) out))
      (delete-temp-dir out))))
