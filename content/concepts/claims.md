---
title: "What a fact carries"
description: "A VivaceGraph claim: its subject, relation and object, who stated it and how they knew, and its two times."
weight: 5
---

A database row says that something is so. It doesn't say who said
so, or how they knew, or whether it was still so last week. A
VivaceGraph *claim* records all of that, and when the store learned
it.

{{< figure-svg name="claim" caption="One claim: the survey team observed pump-7 in field-3. Its subject, relation and object say what; the rest says who, how, and when." >}}

## What it says

A claim has a subject, a relation, and sometimes an object: pump-7 is
*located in* field-3. A claim with no object says something about its
subject alone: field-3 is *flooded*. Subject and object are named by
kind and key, *pump* pump-7, not by a link to a vertex. So a claim can
be about something the store has never seen. When the thing is in the
same store, the engine links them.

Claims come in *families*, which the schema declares. Each family has
one kind for claims about one thing and another for claims between
two.

## Who says so, and how they know

Every claim names its *source*: a person, a team, a sensor, a rule, or
an agent. Every claim also has a *standing*, which says how its source
knows:

- **observed**: seen or measured;
- **inferred**: worked out from other claims, as a rule's conclusions
  are;
- **asserted**: stated on the source's own authority.

Other standings record an absence, a claim that something was *not*
found ([what it knew, and when](../time/)).

When two sources disagree, the store keeps both. What the survey team
saw and what the sensor reports are separate claims. A source that
says the same thing twice is refused the second time.

## Two times

- **When it was so.** A claim holds for a period: pump-7 has been in
  field-3 since 10 January. The period can still be open, and either
  end can be known only roughly.
- **When the store learned it.** Every claim records when it was
  written and, if it is withdrawn, when. Withdrawing closes this
  period. It does not delete the claim.

The first time belongs to the world, the second to the store. With
both, the store can answer "where was pump-7 on 1 February?" and also
"what did we believe on 1 February about where pump-7 was?"

## Read more

- The manual's
  [temporal extents](../../docs/manual/chapter-18-temporal-extents-graph-db-spacetime-optional/)
  chapter, for claims in full.
- The [agent memory guide](../../libraries/cl-llm/agent-memory/), for
  claims as an agent's beliefs.
