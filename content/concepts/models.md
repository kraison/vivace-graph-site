---
title: "Working with a model"
description: "VivaceGraph with a language model: as its memory, as the part that checks and runs the logic it writes, and with vector search beside the symbols."
weight: 7
---

A language model is good at proposing and bad at keeping track. It
forgets between sessions, and it can't show where an answer came from.
VivaceGraph covers both: it can be the model's memory, and it can
check the logic a model writes before running it.

## A memory for an agent

The agent library, cl-llm, gives a model the engine as its memory,
through tools it calls over MCP. The model can record a conclusion with
the facts it rests on, recall what is known about something, record
that it looked and found nothing, withdraw what it wrote, trace why a
conclusion was drawn, and query in Prolog.

What a model reads is ranked by trust. An operator gives an agent
several stores to read, most trusted first, and exactly one it may
write. A model cannot write a conclusion that contradicts a belief in
a more trusted store: the write is refused, and the refusal says why.
The operator sets every bound, such as how many results and how much
work. A model that asks for more gets the bound, not an error.

## Logic a model writes, checked and run

A model can write a Prolog query over its memory. The engine doesn't
take it on trust:

1. **It screens the text.** It refuses characters and syntax a query
   has no use for, such as package names and anything evaluated while
   it is read, and text that is too long or nested too deep.
2. **It allows only known questions:** the store's own types and the
   engine's predicates.
3. **It runs the query read-only,** from one consistent view of the
   store, with an inference budget, a time limit and a cap on rows.

A refusal comes back with the engine's own reason, for the model to
read and fix.

Rules get the same screen. A rule's text is checked and compiled
before it is stored, whoever wrote it, and a rule that does not
compile is refused. A rule that turns out wrong can be retired along
with everything it concluded ([every conclusion
explained](../explain/)). Today a program stores the rules a model
proposes; the agent memory's tools don't include one for it yet.

## Vectors beside the symbols

The engine keeps vectors as well as symbols: a vector index finds the
vertices nearest to a vector by cosine similarity. When the operator
configures an embedding model, the agent memory embeds each thing it
knows about, along with its current beliefs. Its retrieval tool then
finds things by meaning as well as by name. It matches names first,
then adds the closest matches by meaning above a similarity floor. A
known thing with nothing recorded comes back as searched and empty,
not as silence.

## Read more

- [Try it: agent memory](../../try/agent/), for the memory in a
  conversation.
- The [agent memory](../../libraries/cl-llm/agent-memory/) and
  [agent tools](../../libraries/cl-llm/agent-tools/) guides.
- The [guarded query](../../docs/guarded-query/) guide, for the screen
  in full, and the [rules guide](../../docs/rules/) for stored rules.
