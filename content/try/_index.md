---
title: "Try it"
description: "Install VivaceGraph and try the graph, its rules and an agent's memory, in about twenty minutes."
weight: 5
---

About twenty minutes on Linux or macOS. Five of them go to the install
below. The three parts after it stand on their own.

- [The graph](graph/): a small irrigation network, asked questions in
  Prolog.
- [Rules that act](rules/): a rule that fires when a fact arrives, and
  says why.
- [Agent memory](agent/): the same engine as a language model's memory,
  over MCP.

You need a terminal, git, about 4 GB of free memory, and for part 3 an
MCP client such as Claude Code. Everything is written under
`/tmp/vivace-try/`; delete that folder to start over.

None of this is copied from a run that once worked. Every week, and
whenever the guide changes, the install and parts 1 and 2 run as
written on a fresh Debian machine, and parts 1 and 2 must print what
these pages show. Part 3's server is started with its settings and
sent the conversation's tool calls.

Already use Quicklisp? Skip its install below. If any of the five
repositories under *Fetch the libraries* is already in
`~/quicklisp/local-projects/`, move it aside first. Quicklisp loads
whichever copy it finds, and the clone fails on the one already there.

## Install SBCL

{{< guide "install.sh" "sbcl" >}}

On macOS, `brew install sbcl` instead; git and curl are already there.

## Install Quicklisp

Quicklisp fetches the Common Lisp libraries the engine uses. This
installs it in `~/quicklisp/` and loads it every time SBCL starts.

{{< guide "install.sh" "quicklisp" >}}

## Fetch the libraries

Five repositories are not in Quicklisp: the engine, its time library,
the agent library, its MCP library, and the observability library that
one uses. These are the exact commits this site was built from.

{{< clones >}}

## Load the engine

{{< guide "install.sh" "load" >}}

The first load compiles the engine and everything it uses, which takes
a few minutes. After that it takes seconds. Then go on to
[the graph](graph/).
