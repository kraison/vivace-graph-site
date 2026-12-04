;;;; Splitting an Org manual by chapter (plan Task 4).

(in-package #:vgsite)

(defun text-lines (text)
  "Split TEXT at newlines into a list of lines.  A final newline yields
a final empty line, so JOIN-LINES gives TEXT back."
  (uiop:split-string text :separator '(#\Newline)))

(defun join-lines (lines)
  "Join LINES with newlines; the inverse of TEXT-LINES."
  (format nil "~{~A~^~%~}" lines))

(defun blank-line-p (line)
  "True when LINE holds only spaces, tabs or a carriage return."
  (every (lambda (char) (member char '(#\Space #\Tab #\Return)))
         line))

(defun trim-blank-lines (lines)
  "Return LINES without its leading and trailing blank lines."
  (let ((lines (reverse (member-if-not #'blank-line-p
                                       (reverse lines)))))
    (member-if-not #'blank-line-p lines)))

(defun heading-level (line)
  "The number of leading asterisks when LINE is an Org heading, else NIL.
A heading is one or more asterisks followed by a space at column zero."
  (when (and (plusp (length line))
             (char= #\* (char line 0)))
    (let ((end (position #\Space line)))
      (when (and end
                 (plusp end)
                 (loop for i below end
                       always (char= #\* (char line i))))
        end))))

(defun heading-text (line)
  "The text of heading LINE without its asterisks and space, or NIL when
LINE is not a heading.  Leading and trailing whitespace is trimmed."
  (let ((level (heading-level line)))
    (when level
      (string-trim '(#\Space #\Tab #\Return)
                   (subseq line (1+ level))))))


(defun promote-heading (line &optional (by 1))
  "Remove BY asterisks from heading LINE, keeping at least one; leave a
non-heading alone."
  (let ((level (heading-level line)))
    (if (and level (> level 1))
        (subseq line (min by (1- level)))
        line)))

(defun slugify (text)
  "Turn TEXT into a heading id: lowercase, with runs outside [a-z0-9]
replaced by one hyphen and the ends trimmed.  The trap: empty TEXT, or
TEXT that is all Org markup, becomes \"heading\", never an empty id."
  (let ((slug (string-trim
               "-"
               (cl-ppcre:regex-replace-all "[^a-z0-9]+"
                                           (string-downcase text)
                                           "-"))))
    (if (string= slug "") "heading" slug)))

(defun unique-slug (slug used)
  "Return SLUG, or SLUG-2, SLUG-3 and so on when USED already has it.
The result is recorded in the hash table USED and returned."
  (let ((candidate slug)
        (suffix 1))
    (loop while (gethash candidate used)
          do (incf suffix)
             (setf candidate (format nil "~A-~D" slug suffix)))
    (setf (gethash candidate used) t)
    candidate))

(defun property-drawer-start-p (line)
  "True when LINE begins with the :PROPERTIES: keyword, ignoring case."
  (and (>= (length line) 12)
       (string-equal ":PROPERTIES:" line :end2 12)))

(defun property-drawer-end-p (line)
  "True when LINE is the :END: that closes a property drawer."
  (string-equal ":END:"
                (string-right-trim '(#\Space #\Tab #\Return) line)))

(defun custom-id-of-line (line)
  "The value of LINE when it is a :CUSTOM_ID: line, else NIL."
  (multiple-value-bind (match groups)
      (cl-ppcre:scan-to-strings "(?i)^:CUSTOM_ID:\\s*(.*)$" line)
    (when match
      (let ((id (string-trim '(#\Space #\Tab #\Return)
                             (aref groups 0))))
        (unless (string= id "") id)))))

(defun drawer-custom-id (lines start)
  "The :CUSTOM_ID: value in the drawer beginning at index START of the
line vector LINES, or NIL.  It stops at the drawer's :END: line."
  (loop for i from (1+ start) below (length lines)
        for line = (aref lines i)
        do (cond
             ((property-drawer-end-p line) (return nil))
             (t (let ((id (custom-id-of-line line)))
                  (when id (return id)))))))

(defun block-delimiter (line)
  "Return :BEGIN or :END when LINE opens or closes an Org block
(#+begin_src, #+end_example and the like), else NIL."
  (cond ((cl-ppcre:scan "(?i)^[ \\t]*#\\+begin_" line) :begin)
        ((cl-ppcre:scan "(?i)^[ \\t]*#\\+end_" line) :end)))

(defun heading-levels (lines)
  "Return a vector with each of LINES' heading level, or NIL.  A line
inside a block, or one delimiting it, is never a heading: a `* ` line
in a code block is code."
  (let ((in-block nil))
    (map 'vector
         (lambda (line)
           (let ((delimiter (block-delimiter line)))
             (prog1 (and (not in-block) (not delimiter)
                         (heading-level line))
               (case delimiter
                 (:begin (setf in-block t))
                 (:end (setf in-block nil))))))
         lines)))

(defun add-heading-ids (text)
  "Insert a :CUSTOM_ID: drawer under every heading in TEXT, and return
the new text.  Slugs are unique: a repeated heading gains -2, -3.  The
trap: a heading that already has a property drawer is left alone, even
when that drawer has no :CUSTOM_ID:."
  (let* ((lines (coerce (text-lines text) 'vector))
         (levels (heading-levels lines))
         (count (length lines))
         (used (make-hash-table :test #'equal))
         (out '()))
    ;; Reserve ids that existing drawers already claim before generating.
    (loop for i from 0 below count
          when (and (aref levels i)
                    (< (1+ i) count)
                    (property-drawer-start-p (aref lines (1+ i))))
            do (let ((id (drawer-custom-id lines (1+ i))))
                 (when id (setf (gethash id used) t))))
    (flet ((emit (line) (push line out)))
      (loop for i from 0 below count
            for line = (aref lines i)
            do (emit line)
               (when (aref levels i)
                 (unless (and (< (1+ i) count)
                              (property-drawer-start-p
                               (aref lines (1+ i))))
                   (let ((slug (unique-slug
                                (slugify (heading-text line)) used)))
                     (emit ":PROPERTIES:")
                     (emit (format nil ":CUSTOM_ID: ~A" slug))
                     (emit ":END:")))))
      (join-lines (nreverse out)))))

(defun org-title (lines)
  "The value of the first #+TITLE: keyword among LINES, or NIL."
  (loop for line in lines
        do (multiple-value-bind (match groups)
               (cl-ppcre:scan-to-strings
                "(?i)^#\\+TITLE:\\s*(.*)$" line)
             (when match
               (let ((title (string-trim '(#\Space #\Tab #\Return)
                                         (aref groups 0))))
                 (unless (string= title "") (return title)))))))

(defun strip-code-markers (text)
  "TEXT without Org's ~code~ and =verbatim= markers, for titles that
Hugo prints as plain text.  A ~ or = inside a word stays."
  (cl-ppcre:regex-replace-all
   "(?<![^\\s(\\[{\"'])([~=])(\\S|\\S.*?\\S)\\1(?![^\\s)\\]}.,:;!?\"'-])"
   text "\\2"))

(defun split-with-chapters (lines)
  "Split LINES, which include a `** ` heading, into entries.  The index
entry comes first when the preface is not blank; chapters follow with
weights 1, 2 and so on."
  (let ((preamble '())
        (chapters '())
        (part nil)
        (part-content '())
        (chapter nil)
        ;; A part or chapter heading leaves the page, so the property
        ;; drawer right under it goes too: :AFTER-HEADING, then
        ;; :IN-DRAWER until its :END:.
        (skip nil)
        (levels (coerce (heading-levels (coerce lines 'vector)) 'list)))
    (labels
        ((finish-chapter ()
           (when chapter
             (let* ((part-line
                      (when (getf chapter :part)
                        (format nil "#+PART: ~A"
                                (getf chapter :part))))
                    (body (append
                           (when part-line (list part-line))
                           (getf chapter :prefix)
                           (nreverse (getf chapter :lines)))))
               (push (list (getf chapter :title)
                           (slugify (getf chapter :title))
                           body)
                     chapters)
               (setf chapter nil)))))
      (dolist (line lines)
        (let ((level (pop levels)))
          (when (and (eq skip :after-heading)
                     (not (property-drawer-start-p line)))
            (setf skip nil))
          (cond
            ((eq skip :after-heading)
             (setf skip :in-drawer))
            ((eq skip :in-drawer)
             (when (property-drawer-end-p line)
               (setf skip nil)))
            ((eql level 1)
             (finish-chapter)
             (setf part (strip-code-markers (heading-text line))
                   part-content nil
                   skip :after-heading))
            ((eql level 2)
             (finish-chapter)
             (setf chapter
                   (list :title (strip-code-markers (heading-text line))
                         :part part
                         :prefix (nreverse part-content)
                         :lines nil))
             (setf part-content nil
                   skip :after-heading))
            ;; A chapter's sections become level 1, which Hugo draws as
            ;; h2 under the page's h1 (#5).
            (chapter
             (push (if (and level (> level 2))
                       (promote-heading line 2)
                       line)
                   (getf chapter :lines)))
            (part
             (push line part-content))
            (t
             (push line preamble)))))
      (finish-chapter)
      (let ((pre (nreverse preamble))
            (used (make-hash-table :test #'equal))
            (entries '())
            (weight 0))
        (when part-content
          (setf pre (append pre (nreverse part-content))))
        (setf pre (trim-blank-lines pre))
        (when pre
          (push (list (org-title pre) "_index" 0 (join-lines pre))
                entries))
        (dolist (chapter (nreverse chapters))
          (destructuring-bind (title slug body) chapter
            (incf weight)
            (push (list title (unique-slug slug used) weight
                        (join-lines (trim-blank-lines body)))
                  entries)))
        (nreverse entries)))))

(defun split-org (text)
  "Split Org TEXT into a list of (TITLE SLUG WEIGHT BODY) entries: an
_index entry for a non-blank preface, then one per chapter.  A `* `
part heading is folded into the following chapters' bodies as a
#+PART: line, never a page.  The trap: TEXT with no `** ` heading is
one page, slug _index, not zero."
  (let ((lines (text-lines text)))
    (if (find 2 (heading-levels (coerce lines 'vector)))
        (split-with-chapters lines)
        (list (list (org-title lines) "_index" 0 text)))))
