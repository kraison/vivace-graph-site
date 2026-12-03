;;;; Fetching a repository at a ref (plan Task 2).

(in-package #:vgsite-tests)

(def-suite fetch-tests :in vgsite-tests)
(in-suite fetch-tests)

(defun make-temp-dir ()
  "Create and return a fresh temporary directory pathname.
The caller deletes the directory tree."
  (let ((probe (uiop:with-temporary-file (:pathname p :keep nil)
                 p)))
    (let ((dir (uiop:ensure-directory-pathname
                (format nil "~A-dir" (uiop:native-namestring probe)))))
      (ensure-directories-exist dir)
      dir)))

(defmacro with-temp-dir ((var) &body body)
  "Bind VAR to a fresh temporary directory for BODY, then delete it."
  `(let ((,var (make-temp-dir)))
     (unwind-protect (progn ,@body)
       (uiop:delete-directory-tree ,var :validate t
                                        :if-does-not-exist :ignore))))

(defun git-in (dir &rest args)
  "Run git with ARGS in DIR and return its trimmed standard output.
Signals an error if git exits non-zero."
  (string-trim '(#\Space #\Newline #\Return)
               (uiop:run-program
                (append (list "git" "-C" (uiop:native-namestring dir))
                        args)
                :output :string
                :error-output :output)))

(defun write-repo-file (dir relpath text)
  "Write TEXT to RELPATH under DIR, creating parent directories.
Returns the written file's pathname."
  (let ((path (merge-pathnames relpath dir)))
    (ensure-directories-exist path)
    (with-open-file (s path :direction :output :if-exists :supersede
                            :external-format :utf-8)
      (write-string text s))
    path))

(defun make-fixture-repo (dir)
  "Initialise a git repository at DIR with two commits on branch main and
tag v0.1.0 on the first commit.  Returns a file:// URL for DIR.  DIR must
already exist and be empty."
  (git-in dir "init" "-b" "main")
  (git-in dir "config" "user.name" "Test Author")
  (git-in dir "config" "user.email" "test@example.org")
  (git-in dir "config" "commit.gpgsign" "false")
  (git-in dir "config" "tag.gpgsign" "false")
  (write-repo-file dir "README.md" (format nil "v1~%"))
  (write-repo-file dir "docs/only-v1.md" (format nil "first~%"))
  (git-in dir "add" ".")
  (git-in dir "commit" "-m" "First commit")
  (git-in dir "tag" "v0.1.0")
  (uiop:delete-file-if-exists (merge-pathnames "docs/only-v1.md" dir))
  (write-repo-file dir "README.md" (format nil "v2~%"))
  (write-repo-file dir "docs/guide.md" (format nil "guide~%"))
  (git-in dir "add" "-A")
  (git-in dir "commit" "-m" "Second commit")
  (concatenate 'string "file://" (uiop:native-namestring dir)))

(defmacro with-fetch-fixture ((url-var src-var cache-var dest-var)
                              &body body)
  "Set up a fixture repo at SRC-VAR with URL-VAR, plus empty CACHE-VAR
and DEST-VAR directories, and clean all three up afterwards."
  (let ((root (gensym "ROOT")))
    `(with-temp-dir (,root)
       (let ((,src-var (merge-pathnames "origin/" ,root))
             (,cache-var (merge-pathnames "cache/" ,root))
             (,dest-var (merge-pathnames "dest/" ,root)))
         (ensure-directories-exist ,src-var)
         (ensure-directories-exist ,cache-var)
         (ensure-directories-exist ,dest-var)
         (let ((,url-var (make-fixture-repo ,src-var)))
           ,@body)))))

(test fetches-a-branch
  (with-fetch-fixture (url src cache dest)
    (let* ((repo (vgsite::make-repo :name "sample" :url url :ref "main"))
           (sha (fetch-source repo dest :cache cache)))
      (is (= 40 (length sha)))
      (is (equal (git-in src "rev-parse" "main^{commit}") sha))
      (is (equal (format nil "v2~%")
                 (uiop:read-file-string
                  (merge-pathnames "README.md" dest))))
      (is (equal (format nil "guide~%")
                 (uiop:read-file-string
                  (merge-pathnames "docs/guide.md" dest))))
      (is (null (probe-file (merge-pathnames "docs/only-v1.md" dest)))))))

(test fetches-a-tag
  (with-fetch-fixture (url src cache dest)
    (let* ((repo (vgsite::make-repo :name "sample" :url url :ref "v0.1.0"))
           (sha (fetch-source repo dest :cache cache)))
      (is (equal (git-in src "rev-parse" "v0.1.0^{commit}") sha))
      (is (equal (format nil "v1~%")
                 (uiop:read-file-string
                  (merge-pathnames "README.md" dest))))
      (is (equal (format nil "first~%")
                 (uiop:read-file-string
                  (merge-pathnames "docs/only-v1.md" dest))))
      (is (null (probe-file (merge-pathnames "docs/guide.md" dest)))))))

(test refetch-sees-new-commits
  (with-fetch-fixture (url src cache dest)
    (let ((repo (vgsite::make-repo :name "sample" :url url :ref "main")))
      (fetch-source repo dest :cache cache)
      (write-repo-file src "docs/added.md" (format nil "later~%"))
      (git-in src "add" ".")
      (git-in src "commit" "-m" "Third commit")
      (let ((sha2 (fetch-source repo dest :cache cache)))
        (is (equal (git-in src "rev-parse" "main^{commit}") sha2))
        (is (equal (format nil "later~%")
                   (uiop:read-file-string
                    (merge-pathnames "docs/added.md" dest))))))))

(test unknown-ref-signals
  (with-fetch-fixture (url src cache dest)
    (declare (ignore src))
    (let ((repo (vgsite::make-repo :name "sample" :url url
                                   :ref "no-such-ref")))
      (signals fetch-error (fetch-source repo dest :cache cache))
      (handler-case (fetch-source repo dest :cache cache)
        (fetch-error (e)
          (is (not (null (search "no-such-ref"
                                 (princ-to-string e))))))))))

(test dest-is-emptied
  (with-fetch-fixture (url src cache dest)
    (declare (ignore src))
    (write-repo-file dest "stale.txt" "old")
    (write-repo-file dest "nested/stale.txt" "old")
    (let ((repo (vgsite::make-repo :name "sample" :url url :ref "main")))
      (fetch-source repo dest :cache cache)
      (is (null (probe-file (merge-pathnames "stale.txt" dest))))
      (is (null (probe-file (merge-pathnames "nested/stale.txt" dest))))
      (is (not (null (probe-file (merge-pathnames "README.md" dest))))))))

(test cache-dir-honours-env
  (let ((saved (uiop:getenv "VGSITE_CACHE")))
    (unwind-protect
        (progn
          (setf (uiop:getenv "VGSITE_CACHE") "/tmp/custom-vgsite-cache")
          (is (equal "/tmp/custom-vgsite-cache/"
                     (uiop:native-namestring (cache-dir))))
          (setf (uiop:getenv "VGSITE_CACHE") "")
          (is (not (null (search ".cache/vgsite/repos/"
                                 (uiop:native-namestring (cache-dir)))))))
      (if saved
          (setf (uiop:getenv "VGSITE_CACHE") saved)
          (setf (uiop:getenv "VGSITE_CACHE") "")))))
