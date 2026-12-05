---
title: "Every conclusion explained"
description: "What a VivaceGraph conclusion keeps of how it was reached: the rule and its version, the facts it rests on, their sources, and what happens when one of them is withdrawn."
weight: 3
---

When a system says a pump is at risk, the next question is why.
VivaceGraph stores the answer with the conclusion. A rule's conclusion
is a claim like any other, plus a record of how it was reached.

## What a conclusion keeps

- **The rule that drew it, and the rule's version.** The conclusion's
  source is the rule. The version tells a conclusion from an old rule
  apart from one drawn by the current rule.
- **A link to each fact it used.** Pump-7 is at risk because it stands
  in field-3 and field-3 is flooded: two links. A link names the fact
  by what it says, not by where it is stored, so it survives the fact
  being withdrawn and stated again. A fact from another store names
  that store as well.
- **The facts' own sources.** Each fact still says who stated it and
  how they knew. The survey team saw the pump in the field. A sensor
  measured the flood.

So "why is pump-7 at risk?" has an answer all the way down: rule
at-risk, version 1, from these two facts, observed by these two
sources. It works backward too: which conclusions rest on this fact?

A condition the rule needs to be absent, "and no repair is recorded",
is not a fact the conclusion used, so it gets no link.

## When a fact is withdrawn

Nothing a rule concluded is ever deleted. A conclusion that loses its
support is withdrawn, links and all, and both stay readable as what
was once believed. If the support comes back, the conclusion reopens.

Whether a withdrawn fact takes its conclusions with it is the rule's
call. A rule that requires its facts to be current loses its
conclusion when one of them goes. A store that runs its rules forward
does this as the withdrawal commits. Otherwise it happens at the next
run.

## When a rule turns out wrong

Retire it. Say a language model proposed the rule and a review later
rejected it. One transaction disables the rule and withdraws
everything it concluded. Reading the store as it was before the
retirement still shows what the rule had concluded.

## Read more

- [Try it: rules that act](../../try/rules/), which asks why at the end.
- The [rules guide](../../docs/rules/): provenance, and retiring a rule.
