---
title: "Rules that run both ways"
description: "VivaceGraph's rules: backward, to answer a question; forward, from each commit, to keep conclusions current; and productions that act on what is derived."
weight: 2
---

A rule says what follows from what: a pump standing in a flooded field
is at risk. VivaceGraph runs rules in two directions.

## Backward: when you ask

A Prolog rule waits until it is asked. Ask whether pump-7 is at risk,
and the engine works backward from the question to the facts that
would answer it, and answers. Nothing is stored; the next question is
worked out again.

## Forward: when a fact arrives

A rule over *claims*, the engine's sourced facts (see
[what a fact carries](../claims/)), can also be stored, and then its
conclusions are stored too, as claims of their own. A stored rule has a
name and a version, and its text says what it concludes and what it
needs. The engine screens that text as it screens a query a model
sends it, compiles it, and refuses to store a rule that does not
compile.

Run on demand, the stored rules bring their conclusions up to date: a
conclusion still supported is kept, a new one is added, and one no
longer supported is withdrawn. A store can also be set to run forward.
Then every commit that writes claims sends the rules that read those
claims to work as soon as the commit returns, each in a transaction of
its own; nobody calls them. The conclusion follows the fact by
moments, not as part of the same commit.

Rules may depend on each other, and on themselves: the engine orders
them so that each runs after what it reads, and repeats a group that
reads itself until nothing new follows. A rule may say that something
is *not* so, but not about a conclusion that depends on that same
rule's group, since that would have no consistent answer.

## Acting on conclusions

A *production* is a rule with an action. When its conditions become
true, or stop being true, its action is told, and it can write claims
of its own or act outside the store. When several are ready at once,
their declared importance orders them.

A rule can also compare a fact's time with the present: a reading is
stale if it is more than an hour old. The engine sets a timer for the
moment that changes, so the conclusion arrives on time without a new
fact to prompt it.

## Within limits

Every run of a rule is read-only until its conclusions are written,
works from one consistent view of the store, and has limits: how many
steps of inference it may take, how long, and how many answers it may
produce. A run that would exceed them is refused, the conclusions it
would have replaced stand, and the refusal is reported. A rule that
fails never stops the others.

## Read more

- [Try it: rules that act](../../try/rules/), for one rule, forward,
  at a prompt.
- [Every conclusion explained](../explain/), for what a conclusion
  keeps.
- The [rules guide](../../docs/rules/), for all of it, and the manual's
  [Prolog query
  language](../../docs/manual/chapter-6-the-prolog-query-language/)
  for backward rules.
