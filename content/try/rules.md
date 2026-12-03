---
title: "Rules that act"
description: "A rule over sourced facts in VivaceGraph: checked, stored, fired forward when a fact arrives, and asked why."
weight: 2
---

The home page's loop, at an SBCL prompt: a rule is checked and stored,
a fact arrives, the rule fires without anyone asking, and the engine
says why it concluded what it did. Start a fresh
`sbcl --dynamic-space-size 4096`.

## Start

Load the rules, which bring the claims and the query guard with them,
and work in a package of your own that uses the engine's.

{{< guide "2-rules.lisp" "start" >}}
{{< guide-output "2-rules.lisp" "start" >}}

## Define a family of claims

Here every fact is a *claim*: a subject, a relation and perhaps an
object, together with who stated it and how they know it, whether
they observed it or inferred it. A claim family is a
set of claim types; the rules schema adds the records rules and their
derivations are kept in.

{{< guide "2-rules.lisp" "schema" >}}
{{< guide-output "2-rules.lisp" "schema" >}}

## Record a fact

The survey team observed pump-7 standing in field-3.

{{< guide "2-rules.lisp" "fact" >}}
{{< guide-output "2-rules.lisp" "fact" >}}

## Check a rule

A pump standing in a flooded field is at risk. The home page writes
this rule short, as `(<- (at-risk ?pump) (located-in ?pump ?field)
(flooded ?field))`. Here it is in full, as Lisp forms: a head that says
what the rule concludes and a body that says what it needs, each naming
the claim family, the subject's kind and the relation. The engine
stores a rule as text, the way a language model or another program
sends one, and prints forms like these to that text.

Whoever wrote it, the engine does not take a rule on trust. It screens
the text as it screens a query a model sends it, compiles it, and
reports what the rule reads.

{{< guide "2-rules.lisp" "check" >}}
{{< guide-output "2-rules.lisp" "check" >}}

## Store it

A stored rule is compiled again when its transaction commits, and
refused if it does not compile.

{{< guide "2-rules.lisp" "store" >}}
{{< guide-output "2-rules.lisp" "store" >}}

## Let it run forward

From now on, every commit that writes claims runs the rules that read
them, as soon as the commit returns.

{{< guide "2-rules.lisp" "forward" >}}
{{< guide-output "2-rules.lisp" "forward" >}}

## A fact arrives

Sensor-12 reports field-3 flooded. Nothing else is asked: when the
commit returns, the conclusion is already there, a claim like any
other whose source is the rule.

{{< guide "2-rules.lisp" "arrive" >}}
{{< guide-output "2-rules.lisp" "arrive" >}}

## Ask why

Every conclusion keeps its derivation. Its source names the rule and
the rule's version, and its premises are the facts it rests on, each
with its own source and standing.

{{< guide "2-rules.lisp" "why" >}}
{{< guide-output "2-rules.lisp" "why" >}}

Withdraw the flood reading and the conclusion is withdrawn with it,
because the rule asks that both facts are current. The
[rules guide](../../docs/rules/) covers this and the rest: recursion,
negation, productions that act on what is derived, and time.

## Close the graph

{{< guide "2-rules.lisp" "close" >}}
{{< guide-output "2-rules.lisp" "close" >}}

Next, [agent memory](../agent/) gives the same engine to a language
model.
