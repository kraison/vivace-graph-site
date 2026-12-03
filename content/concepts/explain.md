---
title: "Every conclusion explained"
description: "What a VivaceGraph conclusion keeps of how it was reached: the rule and its version, the facts it rests on, their sources, and what happens when one of them is withdrawn."
weight: 3
---

A conclusion a rule reaches is stored as a claim like any other, and it
keeps how it was reached.

## What a conclusion keeps

- **Its source is the rule.** A conclusion's producer names the rule
  that drew it, and it carries the rule's version, so a conclusion
  drawn by an old version of a rule can be told from one drawn by the
  current version.
- **One record for each fact it rests on.** Pump-7 is at risk because
  pump-7 stands in field-3 and field-3 is flooded: two records, each
  linking the conclusion to one of those facts. A record names the
  fact by what it says, not by where it is stored, so the link survives
  the fact being withdrawn and stated again. When the fact came from
  another store, the record names that store too.
- **The facts keep their own sources.** Each fact the conclusion rests
  on still says who stated it and how they knew: the survey team
  observed the pump in the field, and a sensor observed the flood.

So the question "why is pump-7 at risk?" has an answer that goes all
the way down: this rule, version 1, from these two facts, observed by
these two sources. The opposite question works too: which conclusions
rest on this fact?

A condition that a rule requires to be absent, "and no repair is
recorded", is not a fact the conclusion rests on, and has no record.

## When a fact is withdrawn

Nothing a rule concluded is deleted. When a conclusion is no longer
supported it is withdrawn, together with its records, and both stay
readable as what was believed; if it becomes supported again, it is
reopened.

Whether a withdrawn fact withdraws the conclusions resting on it is the
rule's to say: a rule that asks for its facts to be current loses its
conclusion when one of them is withdrawn. A store that runs its rules
forward does this as the withdrawal commits; otherwise it happens at
the next run.

## When a rule turns out wrong

A rule that was wrong, perhaps one a language model proposed and a
review rejected, can be retired. In one transaction the rule is
disabled and everything it concluded is withdrawn. Reading the store as
it was before the retirement still shows what the rule had concluded.

## Read more

- [Try it: rules that act](../../try/rules/), which asks why at the end.
- The [rules guide](../../docs/rules/): provenance, and retiring a rule.
