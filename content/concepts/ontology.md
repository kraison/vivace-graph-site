---
title: "An ontology kept at commit"
description: "The constraints VivaceGraph checks inside every transaction, before it is stored: values, cardinality, domain and range, uniqueness and disjointness."
weight: 4
---

A schema says what kinds of things there are. Constraints say what
must hold of them, and VivaceGraph checks them inside the transaction,
before anything is stored. A transaction that would break one is
stopped whole: nothing it wrote is kept, and the application is told
which constraint and why. It is not retried, since it would break the
same constraint again.

## The constraints

- **Values.** A value may be required, limited to a list (a pump's
  state is running, stopped or broken), written once and never changed,
  or changed only along declared transitions (stopped to running,
  running to broken, never broken to running). A value may also be
  checked by a test of the application's own.
- **Cardinality.** How many edges of a type a vertex may have, going
  out or coming in: a pump is located in at most one field.
- **Domain and range.** Which types an edge may run from and to: a
  *located in* edge runs from a pump to a field. A subtype counts as
  its parent.
- **Uniqueness.** No two vertices of a type share a value, or a
  combination of values: no two pumps with one serial number. An empty
  value is exempt.
- **Disjointness.** Types that nothing can be at once, a pump and a
  field, are checked when the schema is defined. For claims, a subject
  that may belong to only one of several categories is checked at
  commit, and so are claims that may not cover overlapping periods.

## Before committing

An application can ask what a set of changes would break, without
making them: the same checks, run as a dry run, reporting the problems
they find.

## Not yet

Uniqueness across devices that sync with each other while offline,
where two may each accept the same value before they meet, needs an
arbiter on the hub that is not built yet.

## Read more

- The manual's
  [indexes and constraints](../../docs/manual/chapter-8-indexing-views-ordered-unique-and-vector-indexes/)
  chapter, for every constraint, and its
  [temporal extents](../../docs/manual/chapter-18-temporal-extents-graph-db-spacetime-optional/)
  chapter for the claims' own.
