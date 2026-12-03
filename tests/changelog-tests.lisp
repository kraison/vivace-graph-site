;;;; Release notes from a changelog (plan Task 5).

(in-package #:vgsite-tests)

(def-suite changelog-tests :in vgsite-tests)
(in-suite changelog-tests)

(defparameter *sample-changelog*
  (format nil "# Changelog~%~%Notable changes.~%~%## [Unreleased]~%~%~
               - A new [guide](docs/guide.md).~%~%## [5.1.0]~%~%- Older.~%"))

(defun sample-release-notes ()
  "The release notes for *SAMPLE-CHANGELOG* in repo lib at SHA abc123,
with nothing published, so every relative link goes to GitHub."
  (release-notes *sample-changelog* "lib" "abc123"
                 (make-resolver nil "lib" "abc123" "CHANGELOG.md"
                                (make-hash-table :test 'equal))))

(test drops-the-title
  (let ((notes (sample-release-notes)))
    (is (null (search "# Changelog" notes)))
    (is (search "title: \"lib release notes\"" notes))
    (is (search "source: lib/CHANGELOG.md@abc123" notes))
    (is (search "Notable changes." notes))))

(test keeps-sections-in-order
  (let* ((notes (sample-release-notes))
         (unreleased (search "## [Unreleased]" notes))
         (released (search "## [5.1.0]" notes)))
    (is-true (and unreleased released (< unreleased released)))))

(test relative-link-goes-to-github
  (is (search "(https://github.com/kraison/lib/blob/abc123/docs/guide.md)"
              (sample-release-notes))))
