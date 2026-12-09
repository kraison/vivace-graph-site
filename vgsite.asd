;;;; vgsite -- the build behind the vivace-graph website.

(defsystem "vgsite"
  :description "Fetches the documented repositories at a ref, turns their
docs into Hugo content, and checks the site Hugo builds."
  :author "Kevin Thomas Raison"
  :license "MIT"
  :version "0.1.0"
  :depends-on ("cl-ppcre" "uiop")
  :serial t
  :pathname "src/"
  :components ((:file "package")
               (:file "manifest")
               (:file "fetch")
               (:file "org-split")
               (:file "checks")
               (:file "apiref")
               (:file "content")
               (:file "changelog")
               (:file "highlight")
               (:file "wiki")
               (:file "build")
               (:file "pins"))
  :in-order-to ((test-op (test-op "vgsite/tests"))))

(defsystem "vgsite/tests"
  :description "Tests for vgsite."
  :license "MIT"
  :depends-on ("vgsite" "fiveam")
  :serial t
  :pathname "tests/"
  :components ((:file "package")
               (:file "manifest-tests")
               (:file "fetch-tests")
               (:file "org-split-tests")
               (:file "checks-tests")
               (:file "apiref-tests")
               (:file "content-tests")
               (:file "changelog-tests")
               (:file "highlight-tests")
               (:file "pins-tests")
               (:file "guide-tests")
               (:file "wiki-tests")
               (:file "build-tests")
               (:file "wiki-push-tests"))
  :perform (test-op (op c)
             (unless (symbol-call :fiveam :run!
                                  (find-symbol "VGSITE-TESTS"
                                               :vgsite-tests))
               (error "vgsite tests failed."))))
