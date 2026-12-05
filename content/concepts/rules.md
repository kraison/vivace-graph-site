---
title: "Rules that run both ways"
description: "VivaceGraph's rules: backward, to answer a question; forward, from each commit, to keep conclusions current; and productions that act on what is derived."
weight: 2
---

A rule says what follows from what: a pump standing in a flooded field
is at risk. VivaceGraph runs rules in both directions. Ask, and it
works the answer out. Or let the facts arrive, and the conclusion is
already waiting.

## Backward: when you ask

A Prolog rule waits until it is asked. Ask whether pump-7 is at risk,
and the engine works back from the question to the facts that would
answer it. Nothing is stored, so the next question works it out again.

## Forward: when a fact arrives

Working it out again on every question gets expensive when the
answer rarely changes. Forward rules store their answers instead.

A rule over *claims*, the engine's sourced facts ([what a fact
carries](../claims/)), can be stored in the database with a name and a
version. Its conclusions are stored as claims too. The engine does not
take a stored rule on trust: it screens the text the way it screens a
query a model sends, compiles it, and refuses a rule that does not
compile.

You can run the stored rules on demand. A conclusion that is still
supported stays, a new one is added, and one that lost its support is
withdrawn. Or you can set the store to run forward. Then every commit
that writes claims starts the rules that read them, as soon as the
commit returns, each in a transaction of its own. Nobody calls them.
The conclusion lands just after the fact, not inside the same commit.
In the engine's benchmark on a quiet server, the fact's commit and the
rule's step together take 4 to 5 milliseconds. That time stays flat as
the store's history grows from none to 10,000 past claims.

Rules can depend on each other, and on themselves. The engine orders
them so each runs after what it reads, and repeats a group that reads
itself until nothing new follows. A rule may say that something is
*not* so, but not about a conclusion its own group produces, because
that has no consistent answer.

## Acting on conclusions

A *production* is a rule with an action. When its conditions become
true, or stop being true, its action is called. The action can write
claims of its own or do something outside the store. When several are
ready at once, their declared priority sets the order.

Some conclusions change with the clock alone: a reading is stale once
it is an hour old. The engine sets a timer for that moment, so the
conclusion arrives on time with no new fact to prompt it.

## Within limits

A rule that loops or explodes must not take the store down with it.
Every run reads one consistent view of the store and writes nothing
until it finishes. Each run has limits on its steps of inference, its
time, and its answers. A run that would go past them is refused and
the refusal is reported, and the conclusions it would have replaced
stay as they were. One failing rule never stops the others.

## Read more

- [Try it: rules that act](../../try/rules/), for one rule, forward,
  at a prompt.
- [Every conclusion explained](../explain/), for what a conclusion
  keeps.
- The [rules guide](../../docs/rules/), for all of it, and the manual's
  [Prolog query
  language](../../docs/manual/chapter-6-the-prolog-query-language/)
  for backward rules.
