---
title: "Agent memory"
description: "VivaceGraph as a language model's memory over MCP: beliefs it can revise without losing, absences it records, and a Prolog query over what it knows."
weight: 3
---

An agent that forgets everything between sessions has to be told it
all again. The agent library, cl-llm, gives any MCP client the engine
as a memory instead. The agent gets tools to record what it concludes,
recall it, record that it looked and found nothing, and query it all
in Prolog. This part adds the memory to Claude Code and gives you a
short conversation to try.

## Build the server

Build it once now. The first build compiles the agent library and
what it uses, so your client doesn't wait for that the first time it
starts the server.

{{< guide "3-agent.sh" "build" >}}

## Add it to your agent

Run this, then `claude`, in a folder of your own such as
`/tmp/vivace-try/`. The server is added for that folder only. The
settings turn on the guarded Prolog tool, name the agent as the source
of what it records, and keep the memory under
`/tmp/vivace-try/memory/`.

{{< guide "3-agent.sh" "add" >}}

Another MCP client runs the same command: `env`, the five settings,
then the script's full path. Start the client and ask it to list the
vivace-memory server's tools. You should see `conclude`, `recall`,
`conclude-absence` and `query` among them.

## Talk to it

Paste these in one at a time. They name the memory's tools on
purpose: left to itself, an agent answers from the conversation and
its own notes and never touches the server.

{{< chat >}}
*You:* Using the vivace-memory tools, record that pump-7 has stood in
field-3 since 10 January.

*You:* Using them again, record that pump-7 was moved to the depot on
15 March.
{{< /chat >}}

Now quit and start a new session. The answers that follow have to
come from the memory, because this conversation is gone.

{{< chat >}}
*You:* Using the vivace-memory tools, where was pump-7 on 1 February?
And where is it now?

*You:* Has anyone recorded when pump-7 was last inspected? Look in the
memory, and if there is nothing, record that you looked and found none.

*You:* Use the memory's Prolog query tool to list everywhere pump-7 has
been.
{{< /chat >}}

To have an agent use the memory without being told each time, give
it the [graph-memory skill](https://github.com/kraison/cl-llm/tree/main/examples/skills/graph-memory)
from cl-llm.

## What it shows {.not-step}

1. **A belief with its source and time.** The agent records pump-7 in
   field-3 with `conclude`, valid from 10 January, with itself as the
   source.
2. **Revision without loss.** The move is recorded the same way. The
   first belief is not overwritten: it is closed on 15 March and kept,
   marked as superseded by the second.
3. **What it believed then.** `recall` with a date answers from the
   beliefs that held on that date: field-3 on 1 February, the depot
   now.
4. **Looked, and found nothing.** `recall` finds no inspection, and
   `conclude-absence` records that as a fact of its own, with the
   standing *searched-empty*. An absence the agent recorded is a
   different fact from one nobody checked.
5. **A query over its memory.** The guarded Prolog tool runs the
   model's query read-only, within an inference budget and a time
   limit, and returns rows: field-3 and the depot.

The site's check runs the build, starts the server with the settings
in the add line, and makes the tool calls this conversation needs. The
agent's own words are yours to judge.

To start over, quit the client and delete `/tmp/vivace-try/memory/`.
To remove the server, run
`claude mcp remove --scope local vivace-memory` in the same folder.

The [agent memory guide](../../libraries/cl-llm/agent-memory/) covers
the rest: several stores partitioned by trust, a writable working
store, and vector search beside the symbols.
