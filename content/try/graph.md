---
title: "The graph"
description: "A small irrigation network in VivaceGraph: a schema, one transaction, a traversal, Prolog queries, a recursive rule, a shortest path and an index."
weight: 1
---

A farm's fields, the channels that carry water between them, and the
pumps that stand in them. Start SBCL with
`sbcl --dynamic-space-size 4096` and type each step at its prompt.
Under each step is its result: the value of its last form, as SBCL
prints it, but in lower case.

## Start

Load the engine and its graph algorithms, turn its log down to
warnings, and give it a folder of its own. The system directory holds
what every graph in it shares, such as the registry of node types.

{{< guide "1-graph.lisp" "start" >}}
{{< guide-output "1-graph.lisp" "start" >}}

## Define the schema

Fields and pumps are vertex types, each with a name. A pump is
*located in* a field, and a *channel* runs from one field to another;
those two are edge types. The schema comes before the graph that uses
it.

{{< guide "1-graph.lisp" "schema" >}}
{{< guide-output "1-graph.lisp" "schema" >}}

## Store the farm

Four fields, four channels and three pumps, in one transaction: either
all of it is stored or none of it is. An edge's weight is the
channel's length in metres.

{{< guide "1-graph.lisp" "data" >}}
{{< guide-output "1-graph.lisp" "data" >}}

## Walk the graph

Which pumps are in field-3? Find the field, then follow the
*located-in* edges that point at it.

{{< guide "1-graph.lisp" "traverse" >}}
{{< guide-output "1-graph.lisp" "traverse" >}}

## Ask in Prolog

Now the same question in Prolog. Every edge type is a predicate, and
`is-a` tests a vertex's type, so the query reads like the question: a
field named field-3, a pump located in it, and that pump's name.

{{< guide "1-graph.lisp" "query" >}}
{{< guide-output "1-graph.lisp" "query" >}}

## Write a recursive rule

Water that reaches a field may have come from further up. A field
drains into another directly through a channel, or through a channel
to a field that drains into it. Tabling the rule makes the engine
remember its answers, so a loop of channels can't send it round
forever.

{{< guide "1-graph.lisp" "recursion" >}}
{{< guide-output "1-graph.lisp" "recursion" >}}

## Find the shortest path

Graph algorithms are predicates too. Here is the shortest way for
water to get from field-1 to field-4, weighted by channel length:

{{< guide "1-graph.lisp" "shortest-path" >}}
{{< guide-output "1-graph.lisp" "shortest-path" >}}

The direct channel from field-1 to field-3 is 250 metres. Going by way
of field-2 is 200, so the path goes that way.

## Look up by index

An index on the pumps' names finds a pump without scanning them all.

{{< guide "1-graph.lisp" "index" >}}
{{< guide-output "1-graph.lisp" "index" >}}

## Close the graph

Closing writes everything out and removes the marker that says the
graph is open. A graph that was never closed is refused the next time
it is opened, until it has been recovered.

{{< guide "1-graph.lisp" "close" >}}
{{< guide-output "1-graph.lisp" "close" >}}

Next, in [rules that act](../rules/), a rule over facts like these
fires as the facts arrive.
