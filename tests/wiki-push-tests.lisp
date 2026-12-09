;;;; Pushing generated wiki homes to local repositories.

(in-package #:vgsite-tests)

(def-suite wiki-push-tests :in vgsite-tests)
(in-suite wiki-push-tests)

(defmacro with-wiki-push-fixture ((root wiki) &body body)
  (let ((tmp (gensym "TMP"))
        (scratch (gensym "SCRATCH")))
    `(with-temp-dir (,tmp)
       (let* ((,root (merge-pathnames "root/" ,tmp))
              (,wiki (merge-pathnames "alpha.wiki.git/" ,tmp))
              (,scratch (merge-pathnames "scratch/" ,tmp)))
         (uiop:run-program
          (list "git" "init" "--bare" "-b" "master"
                (uiop:native-namestring ,wiki)))
         (uiop:run-program
          (list "git" "clone" (uiop:native-namestring ,wiki)
                (uiop:native-namestring ,scratch))
          :error-output :string)
         (git-in ,scratch "config" "user.name" "Test Author")
         (git-in ,scratch "config" "user.email" "test@example.org")
         (git-in ,scratch "config" "commit.gpgsign" "false")
         (write-repo-file ,scratch "Home.md" (format nil "old~%"))
         (git-in ,scratch "add" "Home.md")
         (git-in ,scratch "commit" "-m" "Initial wiki")
         (git-in ,scratch "push" "origin" "master")
         (write-repo-file
          ,root "build/data/build.json"
          (format nil
                  "{\"repos\": [~
                   {\"name\": \"alpha\", \"url\": \"file://~A/alpha\", ~
                   \"ref\": \"v1.0.0\", \"sha\": \"x\"}, ~
                   {\"name\": \"beta\", \"url\": \"file://~A/beta\", ~
                   \"ref\": \"v2\", \"sha\": \"y\"}]}"
                  (string-right-trim "/" (uiop:native-namestring ,tmp))
                  (string-right-trim "/" (uiop:native-namestring ,tmp))))
         (write-repo-file ,root "build/wiki/alpha/Home.md"
                          (format nil "new~%"))
         ,@body))))

(defun run-wiki-push (root &rest args)
  (uiop:run-program
   (append (list "env" "GIT_AUTHOR_NAME=Test Author"
                 "GIT_AUTHOR_EMAIL=test@example.org"
                 "GIT_COMMITTER_NAME=Test Author"
                 "GIT_COMMITTER_EMAIL=test@example.org"
                 (uiop:native-namestring
                  (asdf:system-relative-pathname :vgsite
                                                 "scripts/push-wikis.sh")))
           args (list (uiop:native-namestring root)))
   :output :string :error-output :string :ignore-error-status t))

(test wiki-push-dry-run-leaves-master
  (with-wiki-push-fixture (root wiki)
    (let ((before (git-in wiki "rev-parse" "master")))
      (multiple-value-bind (out err status) (run-wiki-push root "--dry-run")
        (declare (ignore err))
        (is (= 0 status))
        (is (equal before (git-in wiki "rev-parse" "master")))
        (is (search "not pushed" out))))))

(test wiki-push-update-and-repeat
  (with-wiki-push-fixture (root wiki)
    (multiple-value-bind (out err status) (run-wiki-push root)
      (declare (ignore out err))
      (is (= 0 status)))
    (is (equal (format nil "new~%")
               (uiop:run-program
                (list "git" "-C" (uiop:native-namestring wiki)
                      "show" "master:Home.md")
                :output :string)))
    (let ((subject (git-in wiki "log" "-1" "--format=%s" "master"))
          (before (git-in wiki "rev-parse" "master")))
      (is (search "alpha" subject))
      (is (search "v1.0.0" subject))
      (multiple-value-bind (out err status) (run-wiki-push root)
        (declare (ignore err))
        (is (= 0 status))
        (is (equal before (git-in wiki "rev-parse" "master")))
        (is (search "is current" out))))))

(test wiki-push-missing-wiki-fails
  (with-wiki-push-fixture (root wiki)
    (uiop:delete-directory-tree wiki :validate t)
    (multiple-value-bind (out err status) (run-wiki-push root)
      (declare (ignore out err))
      (is (not (zerop status))))))
