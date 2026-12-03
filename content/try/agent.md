---
title: "Agent memory"
description: "VivaceGraph as a language model's memory over MCP: beliefs it can revise without losing, absences it records, and a Prolog query over what it knows."
weight: 3
---

The agent library, cl-llm, serves the engine to any MCP client as a
memory: tools to record what the agent concludes, recall it, record
that it looked and found nothing, and query it in Prolog. This part
adds it to Claude Code and gives you a short conversation to try.

## Build the server

The first build compiles the agent library and what it uses, so the
client does not wait for that the first time it starts the server.

{{< guide "3-agent.sh" "build" >}}

## Add it to your agent

The settings turn on the guarded Prolog tool, name the agent as the
source of what it records, and keep the memory under
`/tmp/vivace-try/memory/`.

{{< guide "3-agent.sh" "add" >}}

Another MCP client runs the same command: `env`, the five settings,
then the script's full path. Restart the client, and ask it to list
its memory tools; it should name `conclude`, `recall`,
`conclude-absence` and `query` among them.

## Talk to it

Paste these in, one at a time.

{{< chat >}}
*You:* Remember that pump-7 has stood in field-3 since 10 January.

*You:* Pump-7 was moved to the depot on 15 March.

*You:* Where was pump-7 on 1 February? And where is it now?

*You:* Has anyone recorded when pump-7 was last inspected? Look, and if
there is nothing, record that you looked and found none.

*You:* Use a Prolog query over your memory to list everywhere pump-7
has been.
{{< /chat >}}

## What it shows

1. **A belief with its source and time.** The agent records pump-7 in
   field-3 with `conclude`, valid from 10 January, with itself as the
   source.
2. **Revision without loss.** The move is recorded the same way. The
   first belief is not overwritten: it is closed on 15 March and kept,
   marked as superseded by the second.
3. **What it believed then.** `recall` with a date answers from the
   beliefs that held on that date: field-3 on 1 February, the depot
   now. A vector store holds only the latest text, or both with nothing
   to say which was true when.
4. **Looked, and found nothing.** `recall` finds no inspection, and
   `conclude-absence` records that as a fact of its own, with the
   standing *searched-empty*. An absence the agent recorded is
   different from one nobody checked.
5. **A query over its memory.** The guarded Prolog tool runs the
   model's query read-only, within an inference budget and a time
   limit, and returns rows: field-3 and the depot.

The site's check runs the build, starts the server with the settings
in the add line, and makes the tool calls this conversation needs; the
agent's own words are yours to judge.
To start over, delete `/tmp/vivace-try/memory/`. To remove the server,
`claude mcp remove memory`.

The [agent memory guide](../../libraries/cl-llm/agent-memory/) covers
the rest: several stores partitioned by trust, a writable working
store, and vector search beside the symbols.
