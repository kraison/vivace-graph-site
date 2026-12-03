---
title: "The graph"
description: "A small irrigation network in VivaceGraph: a schema, one transaction, a traversal, Prolog queries, a recursive rule, a shortest path and an index."
weight: 1
---

A farm's fields, the channels that carry water between them, and the
pumps that stand in them. Start SBCL with
`sbcl --dynamic-space-size 4096` and type each step at its prompt.
Under each step is its result, the value of its last form, as SBCL
prints it but in lower case.

## Start

Load the engine and its graph algorithms, keep its log to warnings,
and give it a folder of its own. The graph's system directory holds
what every graph in it shares, such as the registry of node types.

{{< guide "1-graph.lisp" "start" >}}
{{< guide-output "1-graph.lisp" "start" >}}

## Define the schema

Fields and pumps are vertex types, with a name each. A pump is
*located in* a field, and a *channel* runs from one field to another;
those are edge types. The schema comes before the graph that uses it.

{{< guide "1-graph.lisp" "schema" >}}
{{< guide-output "1-graph.lisp" "schema" >}}

## Store the farm

Four fields, four channels and three pumps, in one transaction: all of
it is stored, or none of it. An edge's weight is the channel's length
in metres.

{{< guide "1-graph.lisp" "data" >}}
{{< guide-output "1-graph.lisp" "data" >}}

## Walk the graph

Which pumps are in field-3? Find the field, then follow the
*located-in* edges that arrive at it.

{{< guide "1-graph.lisp" "traverse" >}}
{{< guide-output "1-graph.lisp" "traverse" >}}

## Ask in Prolog

The same question as a Prolog query. Every edge type is a predicate,
and `is-a` tests a vertex's type, so the query reads as the question
does: a field named field-3, a pump located in it, and that pump's
name.

{{< guide "1-graph.lisp" "query" >}}
{{< guide-output "1-graph.lisp" "query" >}}

## Write a recursive rule

Water that reaches a field may have come from further up. A field
drains into another directly through a channel, or through a channel to
a field that drains into it. Tabling the rule makes the engine remember
its answers, so a cycle of channels cannot send it round forever.

{{< guide "1-graph.lisp" "recursion" >}}
{{< guide-output "1-graph.lisp" "recursion" >}}

## Find the shortest path

Graph algorithms are predicates too. The shortest way for water from
field-1 to field-4, weighted by the channels' lengths:

{{< guide "1-graph.lisp" "shortest-path" >}}
{{< guide-output "1-graph.lisp" "shortest-path" >}}

The direct channel from field-1 to field-3 is 250 metres; going by way
of field-2 is 200, so the path takes it.

## Look up by index

An index on the pumps' names finds a pump without scanning every one.

{{< guide "1-graph.lisp" "index" >}}
{{< guide-output "1-graph.lisp" "index" >}}

## Close the graph

Closing writes everything out and removes the marker that says the
graph is open. A graph that was never closed is refused when it is next
opened, until it has been recovered.

{{< guide "1-graph.lisp" "close" >}}
{{< guide-output "1-graph.lisp" "close" >}}

Next, [rules that act](../rules/) put a rule over facts like these and
let it fire as they arrive.
