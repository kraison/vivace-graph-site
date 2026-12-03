;;;; Try it, part 1: the graph (content/try/graph.md).  Each region is
;;;; one step of the page; guide/1-graph.lisp.expected is what it prints.

;;; step: start
(ql:quickload (list :graph-db/core :graph-db/algorithms) :silent t)
(in-package :graph-db)
(log:config :warn)
(defparameter *try* "/tmp/vivace-try/graph/")
(uiop:delete-directory-tree (uiop:ensure-directory-pathname *try*)
                            :validate t :if-does-not-exist :ignore)
(setf *system-directory*
      (namestring (ensure-directories-exist
                   (concatenate 'string *try* "system/"))))

;;; step: schema
(def-vertex field () ((name :type string)) :farm)
(def-vertex pump () ((name :type string)) :farm)
(def-edge located-in () () :farm)
(def-edge channel () () :farm)
(setq *graph* (make-graph :farm (concatenate 'string *try* "farm/")
                          :buffer-pool-size 1000))

;;; step: data
(with-transaction ()
  (let ((f1 (make-field :name "field-1"))
        (f2 (make-field :name "field-2"))
        (f3 (make-field :name "field-3"))
        (f4 (make-field :name "field-4")))
    ;; Water runs along channels; the weight is the length in metres.
    (make-channel :from f1 :to f2 :weight 120.0)
    (make-channel :from f2 :to f3 :weight 80.0)
    (make-channel :from f1 :to f3 :weight 250.0)
    (make-channel :from f3 :to f4 :weight 60.0)
    (make-located-in :from (make-pump :name "pump-5") :to f1)
    (make-located-in :from (make-pump :name "pump-6") :to f3)
    (make-located-in :from (make-pump :name "pump-7") :to f3))
  :stored)

;;; step: traverse
(defparameter *field-3*
  (find "field-3" (map-vertices #'identity *graph* :vertex-type 'field
                                                   :collect-p t)
        :key #'name :test #'string=))
(sort (mapcar (lambda (edge) (name (lookup-vertex (from edge))))
              (incoming-edges *field-3* :edge-type 'located-in))
      #'string<)

;;; step: query
(sort (select-flat (?pump)
        (is-a ?f field) (node-slot-value ?f name "field-3")
        (located-in ?p ?f) (node-slot-value ?p name ?pump))
      #'string<)

;;; step: recursion
(<- (drains-into ?a ?b) (channel ?a ?b))
(<- (drains-into ?a ?c) (channel ?a ?b) (drains-into ?b ?c))
(table-functor 'drains-into 2)
(sort (select-flat (?field)
        (is-a ?to field) (node-slot-value ?to name "field-3")
        (drains-into ?from ?to) (node-slot-value ?from name ?field))
      #'string<)

;;; step: shortest-path
(destructuring-bind (path cost)
    (first (select (:flat nil) (?path ?cost)
             (is-a ?from field) (node-slot-value ?from name "field-1")
             (is-a ?to field) (node-slot-value ?to name "field-4")
             (shortest-path ?from ?to ?path ?cost)))
  (list (mapcar #'name path) cost))

;;; step: index
(def-index pump name :farm)
(name (first (index-lookup *graph* 'pump 'name "pump-7")))

;;; step: close
(close-graph *graph*)
