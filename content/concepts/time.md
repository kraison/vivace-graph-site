---
title: "What it knew, and when"
description: "Revision without loss, the kinds of absence, time known only roughly, and reading a VivaceGraph store as it was."
weight: 6
---

What a store believes changes. VivaceGraph keeps what it believed
before, records what it looked for and did not find, and can be read
as it was at an earlier moment.

{{< figure-svg name="revision" caption="Pump-7's location as the store knows it: field-3 from sometime in early January, replaced by the depot on 15 March and kept. On 1 February the answer is field-3. The ring records a search for an inspection that found none." >}}

## Revision without loss

When pump-7 moves to the depot, the new claim does not overwrite the
old one. The old claim's period is closed where the new one's begins,
and both are kept, the old one marked as replaced. Asked where pump-7
was on 1 February, the store answers field-3; asked where it is now,
the depot.

A claim found to be wrong, never true at all, is withdrawn instead. It
stays readable as something once believed, with the moment it was
withdrawn. Rules and the agent memory revise and withdraw this way.
The engine also lets a program replace everything one source stated by
deleting it and writing it afresh; that way keeps no record that the
old claims were once believed, beyond the versions kept for reading
the past.

## The kinds of absence

"Nothing found" means different things, and a store that records only
what it found cannot tell them apart. VivaceGraph records an absence as
a claim, with one of four standings:

- **searched-empty**: a named set of records was searched, and nothing
  was found;
- **determined-empty**: the subject itself means there is nothing to
  find, as for a field that has never been planted;
- **uncovered**: nobody has looked;
- **indeterminate**: it cannot be told whether there is anything to
  find.

An agent that searched its memory for pump-7's last inspection and
found none records that as searched-empty, which is not the same as
never having looked.

## Time known roughly

The start of a period is often known only roughly: sometime in
January. Each end of a period can be a range, from earliest to latest,
or left open. Asked how two such periods relate, before, overlapping,
during and so on, the engine answers with every relation that is still
possible, and says when only one is.

## Reading the past

Every change keeps the version it replaced, for as long as the store
is set to keep versions. A read can name an earlier moment: looking a
node up, scanning a type, following edges, or a whole Prolog query,
each as the store was then. A moment older than what is kept is an
error, never a silently newer answer. Claims can also be read as they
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
