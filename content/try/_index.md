---
title: "Try it"
description: "Install VivaceGraph and try the graph, its rules and an agent's memory, in about twenty minutes."
weight: 5
---

About twenty minutes, on Linux or macOS: five here to install, then
three short parts that each stand on their own.

1. [The graph](graph/): a small irrigation network, asked questions in
   Prolog.
2. [Rules that act](rules/): a rule that fires when a fact arrives,
   and says why.
3. [Agent memory](agent/): the same engine as a language model's
   memory, over MCP.

You need a terminal, git, about 4 GB of free memory, and for part 3 an
MCP client such as Claude Code. Every part writes under
`/tmp/vivace-try/`; to start over, delete that folder. Every command
on these pages is run, as written, on a fresh Debian machine whenever
the site or the commits it pins change.

## Install SBCL

{{< guide "install.sh" "sbcl" >}}

On macOS, `brew install sbcl` instead; git and curl are already there.

## Install Quicklisp

Quicklisp fetches the Common Lisp libraries the engine uses. This
installs it in `~/quicklisp/` and loads it each time SBCL starts.

{{< guide "install.sh" "quicklisp" >}}

## Fetch the libraries

Five repositories are not in Quicklisp: the engine, its time library,
the agent library, its MCP library and the condition library under it.
These are the commits this site was built from.

{{< clones >}}

## Load the engine

{{< guide "install.sh" "load" >}}

The first load compiles the engine and everything it uses, which takes
a few minutes. After that it takes seconds. Then go on to
[the graph](graph/).
