---
title: "The graph and its questions"
description: "VivaceGraph's typed vertices and edges, its transactions, and questions asked of the graph in Prolog: recursion, tabling, graph algorithms, indexes and views."
weight: 1
---

A table stores rows, and a question that crosses several tables joins
them. A graph stores things and the links between them, so "what
drains into field-4?" follows links instead.

VivaceGraph stores a typed graph. Each thing is a *vertex* of a
declared type, and each link is an *edge* of a declared type. Both
carry named values. On the farm, fields and pumps are vertex types.
*Located in* and *channel* are edge types, and a channel runs from one
field to another with a weight: its length. A subtype inherits its
parent's values and turns up wherever the parent is asked for.

The graph is stored that way on disk too. The engine manages its own
memory-mapped files; there is no other database underneath.

## Changes are transactions

Every change runs inside a transaction, which is stored whole or not
at all.

Many transactions run at once. Each one records what it read and what
it wrote. At commit, the engine checks whether anything it read has
changed since. If it has, the transaction rolls back and runs again.
After repeated conflicts it runs alone.

In the engine's own benchmark, on a quiet server with two Xeon Silver
processors, one thread commits about 4,000 single-insert transactions
a second. Sixteen threads writing to the same graph commit about 1,400
a second between them, and 64 about 1,200. Commits take turns at the
moment of commit, so extra writers wait their turn instead of adding
throughput.

The check compares the records each transaction touched. Two that
touch different records never conflict, even when together they break
an assumption neither of them saw.

## Questions are Prolog

You ask questions in Prolog, a language of patterns with blanks. Each
edge type is a pattern with two places: "pump P is located in field F"
has two blanks. Each vertex type can be tested for. You state what must
be true, say a field named field-3 with a pump in it, and the engine
finds every way to make it true and fills in the blanks.

Questions can be named and can call each other, or themselves. "A
field drains into another if a channel runs between them, or if a
channel runs to a field that drains into it" calls itself, and asking
it walks up the network as far as the channels go. Mark that rule
*tabled* and the engine remembers its answers as it goes, so a loop of
channels ends instead of running round forever.

## Algorithms are questions too

The common graph algorithms answer as patterns: the shortest path
between two vertices and its cost, the distance between them, whether
one reaches the other, connected components, a vertex's degree,
PageRank, and hub and authority scores. They read the graph and change
nothing. Programs can also call A* search, similarity, all-pairs
paths, clustering and maximum flow directly.

## Indexes and views

Without an index, finding a pump by its name means looking at every
pump. An index goes straight to it. Among 20,000 vertices, an indexed
lookup takes about 21 microseconds. The same lookup by scanning takes
about 32 milliseconds, some 1,500 times longer.

- **Ordered:** a value, or a range of values.
- **Unique:** the same, and it refuses a second vertex with that
  value, or that combination of values.
- **Vector:** the vertices nearest to a vector by similarity.
- **Spatial:** what lies near a point or inside a shape.

A *view* is an index you define. For each vertex of a type, it says
which keys to file the vertex under. It can also reduce everything
filed under one key to a single total.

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
