---
title: "What it knew, and when"
description: "Revision without loss, the kinds of absence, time known only roughly, and reading a VivaceGraph store as it was."
weight: 6
---

Most stores overwrite. Update pump-7's location and the old one is
gone, along with any trace that you once believed it. VivaceGraph keeps
the old belief. It also records searches that found nothing, and it
can answer as of an earlier moment.

{{< figure-svg name="revision" caption="Pump-7's location as the store knows it: field-3 from sometime in early January, replaced by the depot on 15 March and kept. On 1 February the answer is field-3. The ring records a search for an inspection that found none." >}}

## Revision without loss

When pump-7 moves to the depot, the new claim doesn't overwrite the
old one. The old claim's period closes where the new one's begins.
Both are kept, and the old one is marked as replaced. Ask where pump-7
was on 1 February and the answer is field-3. Ask where it is now and
the answer is the depot.

A claim that turns out wrong, never true at all, is withdrawn
instead. It stays readable as something once believed, with the moment
it was withdrawn. Rules and the agent memory revise and withdraw this
way. A program can also replace everything one source stated by
deleting it and writing it again. That way keeps no record that the
old claims were once believed, beyond the versions kept for reading
the past.

## The kinds of absence

"Nothing found" can mean several things, and a store that records only
what it found cannot tell them apart. VivaceGraph records an absence as
a claim, with one of four standings:

- **searched-empty**: a named set of records was searched and nothing
  turned up;
- **determined-empty**: there is nothing to find, by the nature of the
  subject, as for a field that has never been planted;
- **uncovered**: nobody has looked;
- **indeterminate**: there is no telling whether anything is there.

An agent that searches its memory for pump-7's last inspection and
finds none records searched-empty. That is a different fact from never
having looked.

## Time known roughly

The start of a period is often known only roughly: sometime in
January. Either end of a period can be a range, from earliest to
latest, or left open. Ask how two such periods relate, before,
overlapping, during and so on, and the engine answers with every
relation still possible. It tells you when only one is.

## Reading the past

Every change keeps the version it replaced, for as long as the store
is set to keep versions. A read can name an earlier moment: looking up
a node, scanning a type, following edges, or a whole Prolog query, each
as the store was then. A moment older than the kept versions is an
error, never a quietly newer answer. Claims can also be read as they
stood when they were recorded. Indexes answer for the present only,
for now.

## Read more

- The [time travel](../../docs/time-travel/) guide, and the manual's
  [versioned nodes](../../docs/manual/chapter-12-mvcc-immutable-versioned-nodes/)
  and
  [temporal extents](../../docs/manual/chapter-18-temporal-extents-graph-db-spacetime-optional/)
  chapters.
- [cl-temporal-extent](../../libraries/cl-temporal-extent/), for time
  known roughly.
- [Try it: agent memory](../../try/agent/), for revision and absence
  in a conversation.
