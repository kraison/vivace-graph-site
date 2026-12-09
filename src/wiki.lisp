;;;; Render a repository's GitHub wiki Home and check its links.

(in-package #:vgsite)

(define-condition wiki-error (error)
  ((message :initarg :message :reader wiki-error-message))
  (:report (lambda (c s) (write-string (wiki-error-message c) s))))

(defun wiki-version (ref)
  "Drop a leading v from REF when it is followed by a digit."
  (if (and (> (length ref) 1)
           (char= (char ref 0) #\v)
           (digit-char-p (char ref 1)))
      (subseq ref 1)
      ref))

(defun render-wiki-home (template &key version tag site repo)
  "Fill TEMPLATE with release and URL values. Signal on an unknown token."
  (cl-ppcre:regex-replace-all
   "\\{\\{([^{}\\n]+)\\}\\}" template
   (lambda (token name)
     (cond ((string= name "version") version)
           ((string= name "tag") tag)
           ((string= name "site") site)
           ((string= name "repo") repo)
           (t (error 'wiki-error
                     :message (format nil "unknown token ~A" token)))))
   :simple-calls t))

(defun wiki-target-exists-p (path dir &key allow-directory)
  "True when PATH names a file under DIR, or with ALLOW-DIRECTORY a
directory.  A PATH ending in / names a directory, never a file."
  (when (and (not allow-directory) (uiop:string-suffix-p path "/"))
    (return-from wiki-target-exists-p nil))
  (let* ((target (merge-pathnames (uiop:parse-native-namestring path) dir))
         (found (or (uiop:file-exists-p target)
                    (when allow-directory
                      (uiop:directory-exists-p
                       (uiop:ensure-directory-pathname target))))))
    (and found (uiop:subpathp found (truename dir)))))

(defun check-wiki-links (text &key label site-url repo-url ref
                              public-dir src-dir)
  "Return problems for inline links into the built site or the fetched ref."
  (let* ((blob-prefix (format nil "~A/blob/~A/" repo-url ref))
         (tree-prefix (format nil "~A/tree/~A/" repo-url ref))
         (public-dir (uiop:ensure-directory-pathname public-dir))
         (src-dir (uiop:ensure-directory-pathname src-dir))
         (problems '()))
    (cl-ppcre:do-register-groups (ticks bang link destination)
        (*markdown-token-scanner* text)
      (declare (ignore ticks))
      (when (and link (string= bang ""))
        (let* ((url (subseq destination 0
                            (cl-ppcre:scan "[)\\s?#]" destination)))
               (reason
                 (cond
                   ((uiop:string-prefix-p site-url url)
                    (let* ((path (subseq url (length site-url)))
                           (file (if (or (zerop (length path))
                                         (char= (char path
                                                      (1- (length path)))
                                                #\/))
                                     (concatenate 'string path "index.html")
                                     path)))
                      (unless (wiki-target-exists-p file public-dir)
                        (format nil "no page for ~A" url))))
                   ((or (uiop:string-prefix-p blob-prefix url)
                        (uiop:string-prefix-p tree-prefix url))
                    (let* ((tree (uiop:string-prefix-p tree-prefix url))
                           (prefix (if tree tree-prefix blob-prefix))
                           (path (subseq url (length prefix))))
                      (unless (wiki-target-exists-p path src-dir
                                                    :allow-directory tree)
                        (format nil "~A has no ~A" ref path)))))))
          (when reason
            (push (format nil "~A: ~A" label reason) problems)))))
    (nreverse problems)))
