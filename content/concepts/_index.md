---
title: "Concepts"
description: "How VivaceGraph works, explained without Lisp: the graph, its rules, explanations, ontology, claims, time, and working with a language model."
weight: 8
---

These pages explain how VivaceGraph works, for readers who don't know
Lisp. Each stands on its own and ends with where to read more. The
examples come from [Try it](../try/): a farm's fields, the channels
between them, and the pumps that stand in them.

Read them in order for the whole picture. Pages 1 to 4 are the engine.
Pages 5 and 6 are what a fact carries and how facts change over time.
Page 7 is what a language model does with all of it.

1. [The graph and its questions](graph/): typed vertices and edges,
   and questions asked of them in Prolog.
2. [Rules that run both ways](rules/): backward to answer a question,
   forward to keep conclusions current, and productions that act.
3. [Every conclusion explained](explain/): what a conclusion keeps of
   how it was reached.
4. [An ontology kept at commit](ontology/): constraints a transaction
   must meet before anything is stored.
5. [What a fact carries](claims/): a claim's source, its standing and
   its two times.
6. [What it knew, and when](time/): revision without loss, the kinds of
   absence, time known only roughly, and reading the past.
7. [Working with a model](models/): the engine as an agent's memory,
   and as the part that checks a model's logic before running it.
