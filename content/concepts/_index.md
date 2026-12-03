---
title: "Concepts"
description: "What VivaceGraph is and does, explained without Lisp: the graph, its rules, explanations, ontology, claims, time, and working with a language model."
weight: 8
---

These pages explain what VivaceGraph does, for readers who don't know
Lisp. Each one stands on its own and ends with where to read more: the
manual chapter, the guide or the library that covers it in full.
Where an example helps, it is the one [Try it](../try/) uses: a farm's
fields, the channels between them, and the pumps that stand in them.

Read them in order for the whole picture. The first four are the
engine itself; the next two are what its facts carry and how they
change; the last is what a language model does with all of it.

1. [The graph and its questions](graph/): vertices and edges with
   types, and questions asked of them in Prolog.
2. [Rules that run both ways](rules/): backward to answer a question,
   forward to keep conclusions current, and productions that act.
3. [Every conclusion explained](explain/): what each conclusion keeps
   of how it was reached.
4. [An ontology kept at commit](ontology/): the constraints a
   transaction must meet before it is stored.
5. [What a fact carries](claims/): a claim's source, its standing and
   its two times.
6. [What it knew, and when](time/): revision without loss, the kinds of
   absence, time known only roughly, and reading the past.
7. [Working with a model](models/): the engine as an agent's memory,
   and as the symbolic half that checks a model's logic.
