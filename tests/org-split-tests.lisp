;;;; Splitting the manual by chapter (plan Task 4).

(in-package #:vgsite-tests)

(def-suite org-split-tests :in vgsite-tests)
(in-suite org-split-tests)

(defparameter *chaptered-manual*
  (format nil "#+TITLE: The Manual~%~%~
Preface line.~%~%~
* Part One~%~%~
** Chapter One~%First body.~%~%~
*** Section One~%Nested.~%~%~
** Chapter Two~%Second body.~%~%~
** Chapter Three~%Third body.~%"))

(test ids-are-slugs
  (let ((out (add-heading-ids
              (format nil "** Chapter 9: The REST API (~~rest.lisp~~)~%"))))
    (is (search ":CUSTOM_ID: chapter-9-the-rest-api-rest-lisp" out))))

(test ids-are-unique
  (let ((out (add-heading-ids
              (format nil "*** Example~%body~%*** Example~%"))))
    (is (search (format nil ":CUSTOM_ID: example~%") out))
    (is (search (format nil ":CUSTOM_ID: example-2~%") out))))

(test existing-drawer-kept
  (let* ((text "** Kept
:PROPERTIES:
:CUSTOM_ID: keep-me
:END:
")
         (out (add-heading-ids text)))
    (is (string= text out))
    (is (= 1 (cl-ppcre:count-matches ":PROPERTIES:" out)))))

(test splits-chapters
  (let ((entries (split-org *chaptered-manual*)))
    (is (= 4 (length entries)))
    (is (equal '("_index" "chapter-one" "chapter-two" "chapter-three")
               (mapcar #'second entries)))
    (is (equal "The Manual" (first (first entries))))
    (is (equal '(0 1 2 3) (mapcar #'third entries)))
    (is (equal '(1 2 3) (mapcar #'third (rest entries))))
    (is (equal "Chapter One" (first (second entries))))
    (is (search "First body." (fourth (second entries))))))

(test part-heading-becomes-front-matter
  (let* ((text (format nil "* Part One~%~%** Chapter One~%Body.~%"))
         (entries (split-org text))
         (body (fourth (first entries))))
    (is (= 1 (length entries)))
    (is (eql 0 (search "#+PART: Part One" body)))
    (is (null (search "* Part" body)))))

(test no-chapters-is-one-page
  (let* ((text (format nil "#+TITLE: Solo~%~%Just text.~%"))
         (entries (split-org text)))
    (is (= 1 (length entries)))
    (is (equal "Solo" (first (first entries))))
    (is (equal "_index" (second (first entries))))
    (is (equal text (fourth (first entries))))))

(test subtree-promoted
  ;; A chapter's sections become top-level headings, which Hugo's Org
  ;; renderer draws as h2 under the page's h1 (#5).
  (let* ((entries (split-org (format nil "** Chapter~%*** Sub~%Text.~%~
                                          **** Deeper~%More.~%")))
         (body (fourth (first entries))))
    (is (eql 0 (search "* Sub" body)))
    (is (null (search "** Sub" body)))
    (is (search (format nil "~%** Deeper") body))
    (is (null (search "*** Deeper" body)))))

(test no-dangling-drawers
  ;; A chapter's and a part's headings leave the page; their drawers,
  ;; which add-heading-ids put there, must leave with them.
  (let* ((text (format nil "* Part I~%Intro.~%** Chapter 1~%Body.~%~
                            *** Sub~%Sub body.~%"))
         (entries (split-org (add-heading-ids text)))
         (body (fourth (first entries))))
    (is (null (search ":CUSTOM_ID: part-i" body)))
    (is (null (search ":CUSTOM_ID: chapter-1" body)))
    (is (search (format nil "~%* Sub~%:PROPERTIES:~%:CUSTOM_ID: sub")
                body))
    (is (search "Intro." body))))

(test headings-in-blocks-ignored
  ;; Lines that look like headings inside a block are code, not
  ;; headings: no ids, no parts, no chapters.
  (let* ((text (format nil "** Chapter~%#+begin_src sh~%* item~%~
                            ** not a chapter~%#+end_src~%Text.~%"))
         (ided (add-heading-ids text))
         (entries (split-org ided)))
    (is (= 1 (length (cl-ppcre:all-matches-as-strings ":CUSTOM_ID:"
                                                        ided))))
    (is (= 1 (length entries)))
    (is (search (format nil "* item~%** not a chapter")
                (fourth (first entries))))))

(test chapter-titles-drop-code-markers
  ;; #+TITLE is not Org-rendered, so ~rest.lisp~ would show its tildes.
  (let ((entries (split-org (format nil "* Part =One=~%~
                                         ** Chapter 9: The REST API ~
                                         (~~rest.lisp~~)~%Body.~%~
                                         ** Keep a~~b and x=y~%Body.~%"))))
    (is (equal '("Chapter 9: The REST API (rest.lisp)" "Keep a~b and x=y")
               (mapcar #'first entries)))
    (is (string= "chapter-9-the-rest-api-rest-lisp" (second (first entries))))
    (is (search "#+PART: Part One" (fourth (first entries))))))
