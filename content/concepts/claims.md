---
title: "What a fact carries"
description: "A VivaceGraph claim: its subject, relation and object, who stated it and how they knew, and its two times."
weight: 5
---

A database row says that something is so. A VivaceGraph *claim* also
says who says so, how they know, when it was so, and when the store
learned it.

{{< figure-svg name="claim" caption="One claim: the survey team observed pump-7 in field-3. Its subject, relation and object say what; the rest says who, how, and when." >}}

## What it says

A claim has a subject, a relation, and perhaps an object: pump-7 is
*located in* field-3. A claim with no object says something of its
subject alone: field-3 is *flooded*. Subject and object are named by
their kind and their key, *pump* pump-7, rather than by a link to a
vertex, so a claim can be made about something the store has never
seen; when the thing is in the same store, the engine links them.

Claims come in *families*, which the schema declares, each with a kind
for claims about one thing and a kind for claims between two.

## Who says so, and how they know

Every claim names its *source*: a person, a team, a sensor, a rule, or
an agent. And every claim has a *standing*, how its source knows it:

- **observed**: seen or measured;
- **inferred**: worked out from other claims, as a rule's conclusions
  are;
- **asserted**: stated, on the source's authority.

There are standings for absence too, for claims that something was
*not* found ([what it knew, and when](../time/)).

Two sources may disagree, and the store keeps both: what the survey
team saw and what the sensor reports are different claims. A source
that says the same thing twice is refused the second time.

## Two times

- **When it was so.** A claim holds for a period: pump-7 has been in
  field-3 since 10 January. A period can be open, still holding, and
  its ends can be known only roughly.
- **When the store learned it.** Every claim records when it was
  written and, if it is withdrawn, when that happened. Withdrawing
  closes this period; it does not delete the claim.

The first time is the world's; the second is the store's. Together
they answer both "where was pump-7 on 1 February?" and "what did we
believe on 1 February about where pump-7 was?"

## Read more

- The manual's
  [temporal extents](../../docs/manual/chapter-18-temporal-extents-graph-db-spacetime-optional/)
  chapter, for claims in full.
- The [agent memory guide](../../libraries/cl-llm/agent-memory/), for
  claims as an agent's beliefs.
