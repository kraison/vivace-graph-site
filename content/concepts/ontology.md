---
title: "An ontology kept at commit"
description: "The constraints VivaceGraph checks inside every transaction, before it is stored: values, cardinality, domain and range, uniqueness and disjointness."
weight: 4
---

Bad data is cheapest to stop before it is stored. A schema says what
kinds of things there are; constraints say what must hold of them.
VivaceGraph checks constraints inside the transaction, before anything
is written. A transaction that breaks one fails whole. Nothing it
wrote is kept, and the error names the constraint and why. It is not
retried, because it would fail the same way again.

## The constraints

- **Values.** A value can be required, limited to a list (a pump is
  running, stopped or broken), written once and never changed, or
  changed only along declared transitions: stopped to running, running
  to broken, never broken to running. A value can also be checked by a
  test the application supplies.
- **Cardinality.** How many edges of a type a vertex may have, going
  out or coming in. A pump is located in at most one field.
- **Domain and range.** Which types an edge may run from and to. A
  *located in* edge runs from a pump to a field, and a subtype counts
  as its parent.
- **Uniqueness.** No two vertices of a type share a value, or a
  combination of values: no two pumps with one serial number. An empty
  value is exempt.
- **Disjointness.** Types that nothing can be at once, such as a pump
  and a field, are checked when the schema is defined. For claims, the
  engine checks at commit that a subject belongs to at most one of a
  set of categories, and that claims which must not overlap in time
  don't.

## Check before you commit

An application can ask what a set of changes would break without
making them. The same checks run as a dry run and report what they
find.

## Not yet

Uniqueness across devices that sync while offline is not enforced.
Two devices can each accept the same value before they meet, and
settling that needs an arbiter on the hub that is not built yet.

## Read more

- The manual's
  [indexes and constraints](../../docs/manual/chapter-8-indexing-views-ordered-unique-and-vector-indexes/)
  chapter, for every constraint, and its
  [temporal extents](../../docs/manual/chapter-18-temporal-extents-graph-db-spacetime-optional/)
  chapter for the claims' own.
