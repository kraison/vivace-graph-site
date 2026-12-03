---
title: "The graph and its questions"
description: "VivaceGraph's typed vertices and edges, its transactions, and questions asked of the graph in Prolog: recursion, tabling, graph algorithms, indexes and views."
weight: 1
---

VivaceGraph stores a graph: things, and the relations between them.
Every thing is a *vertex* of a declared type, every relation an *edge*
of a declared type, and both carry named values. On a farm, fields and
pumps are vertex types with a name each; *located in* and *channel* are
edge types, and every edge goes from one vertex to another with a
weight, such as a channel's length. A type may build on another: a
subtype has its parent's values and is found wherever its parent is
asked for.

## Changes are transactions

Every change happens inside a transaction, and a transaction is stored
whole or not at all. Many can run at once. Each keeps a record of what
it read and wrote, and when it commits the engine checks that nothing
it depended on changed in the meantime; if something did, the
transaction is rolled back and run again, and after repeated conflicts
it runs alone. The check compares what transactions touched, so two
that touch different things never conflict, even when together they
break an assumption neither saw.

## Questions are Prolog

Questions are asked in Prolog, a language of patterns. Every edge type
is a pattern of two places, so "pump P is located in field F" is a
question with two blanks; every vertex type can be tested for. A query
states what must be true, such as a field named field-3 with a pump
located in it, and the engine finds every way to make it so, binding
the blanks to the vertices that fit.

Questions can be named and built from one another. "A field drains
into another if a channel runs between them, or if a channel runs to a
field that drains into it" is a rule that refers to itself, and asking
it walks as far up the network as the channels go. Marking such a rule
as *tabled* makes the engine remember its answers as it goes, so a
cycle of channels ends instead of running round forever.

## Algorithms are questions too

The common graph algorithms answer as patterns as well: the shortest
path between two vertices and its cost, the distance between them,
whether one can reach the other, connected components, a vertex's
degree, PageRank, and hub and authority scores. They read the graph and
change nothing. A* search, similarity, all-pairs paths, clustering and
maximum flow are there for programs that call them directly.

## Indexes and views

An index answers a question about a value without visiting every
vertex:

- **ordered**, for a value or a range of values;
- **unique**, which also refuses a second vertex with the same value,
  or the same combination of values;
- **vector**, for the vertices nearest to a vector by similarity;
- **spatial**, for what lies near a point or within a shape.

A *view* is an index the application defines: it says, for every vertex
of a type, which keys to file it under, and may also say how to combine
what is filed under one key into a total.

## Read more

- [Try it: the graph](../../try/graph/), for all of this at a prompt.
- The manual: [the object
  model](../../docs/manual/chapter-4-the-object-model/),
  [transactions](../../docs/manual/chapter-5-transactions-and-concurrency/),
  [the Prolog query
  language](../../docs/manual/chapter-6-the-prolog-query-language/),
  [indexes and
  views](../../docs/manual/chapter-8-indexing-views-ordered-unique-and-vector-indexes/),
  [spatial queries](../../docs/manual/chapter-13-spatial-queries/) and
  [graph algorithms](../../docs/manual/chapter-14-graph-algorithms/).
