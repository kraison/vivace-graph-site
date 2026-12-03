;;;; Try it, part 2: rules that act (content/try/rules.md).  Each region
;;;; is one step of the page; guide/2-rules.lisp.expected is what it
;;;; prints.

;;; step: start
(ql:quickload :graph-db/rules :silent t)
(defpackage :try-rules (:use :cl :graph-db :graph-db.spacetime))
(in-package :try-rules)
(log:config :warn)
(defparameter *try* "/tmp/vivace-try/rules/")
(uiop:delete-directory-tree (uiop:ensure-directory-pathname *try*)
                            :validate t :if-does-not-exist :ignore)
(setf *system-directory*
      (namestring (ensure-directories-exist
                   (concatenate 'string *try* "system/"))))

;;; step: schema
(def-claim-classes field-claim :farm)
(graph-db.rules:def-rules-schema :farm)
(setq *graph* (make-graph :farm (concatenate 'string *try* "farm/")
                          :buffer-pool-size 1000))

;;; step: fact
(with-transaction ()
  (make-field-claim-binary :subject-namespace :pump :subject-key "pump-7"
                           :relation "located-in"
                           :object-namespace :field :object-key "field-3"
                           :producer "survey" :standing :observed)
  :stored)

;;; step: check
(defparameter *head* "(claim ?d field-claim \"pump\" ?p \"at-risk\" nil nil)")
(defparameter *body*
  "(claim ?a field-claim \"pump\" ?p \"located-in\" \"field\" ?f)
   (claim ?b field-claim \"field\" ?f \"flooded\" nil nil)
   (claim-current ?a) (claim-current ?b)")
(graph-db.rules:compiled-rule-reads
 (graph-db.rules:compile-rule
  *graph* (graph-db.rules:make-rule-spec :name "at-risk" :version "1"
                                         :family "field-claim"
                                         :head *head* :body *body*)))

;;; step: store
(with-transaction ()
  (graph-db.rules:make-rule :graph *graph* :name "at-risk" :version "1"
                            :family "field-claim"
                            :head *head* :body *body*)
  :stored)

;;; step: forward
(graph-db.rules:enable-forward-rules *graph*)
(graph-db.rules:forward-rules-enabled-p *graph*)

;;; step: arrive
(with-transaction ()
  (make-field-claim-unary :subject-namespace :field :subject-key "field-3"
                          :relation "flooded"
                          :producer "sensor-12" :standing :observed)
  :stored)
(mapcar (lambda (c) (list (claim-subject-key c) (claim-relation c)))
        (claims-by-producer *graph* 'field-claim "rule/at-risk"))

;;; step: why
(let ((at-risk (first (claims-by-producer *graph* 'field-claim
                                          "rule/at-risk"))))
  (list :rule (claim-producer at-risk) (claim-rule-version at-risk)
        :because (sort (mapcar (lambda (p)
                                 (list (claim-relation p) (claim-producer p)
                                       (claim-standing p)))
                               (graph-db.rules:premises-of *graph* at-risk))
                       #'string< :key #'first)))

;;; step: close
(graph-db.rules:disable-forward-rules *graph*)
(close-graph *graph*)
