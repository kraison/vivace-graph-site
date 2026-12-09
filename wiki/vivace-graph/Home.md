# VivaceGraph

Most databases store facts and leave the reasoning to your code.
VivaceGraph does both. It is a graph database with a Prolog engine and
a rule system built in, in one Common Lisp library. The graph lives in
the engine's own memory-mapped files; there is no other database
underneath.

**Current release: [{{version}}]({{repo}}/releases/tag/{{tag}}).**

This wiki is this one page. The documentation is on the website, built
from the {{tag}} tag, and in the repository.

## On the website

- [Try it]({{site}}try/): install the engine, then try a graph, its
  rules and an agent's memory, in about twenty minutes.
- [Concepts]({{site}}concepts/): how VivaceGraph works, explained
  without Lisp.
- [Documentation]({{site}}docs/): the README with the supported Lisps,
  then rules, time travel, guarded queries and the architecture.
- [The developer's manual]({{site}}docs/manual/): the storage engine,
  transactions, queries, views, replication, backup and recovery.
- [API reference]({{site}}api/): every exported symbol, one page per
  package.
- [Release notes]({{site}}news/releases/vivace-graph/): what each
  release changed, and what an upgrade needs.

## In the repository

- [The source at {{tag}}]({{repo}}/tree/{{tag}})
- [Issues]({{repo}}/issues): report a bug or ask a question.
- [Running the tests]({{repo}}/blob/{{tag}}/tests/README.md)
- [Notes for contributors]({{repo}}/blob/{{tag}}/docs/codebase-notes.md)

The website's deploy writes this page at each release, so an edit made
here is lost at the next one. Change
[its template](https://github.com/kraison/vivace-graph-site/blob/main/wiki/vivace-graph/Home.md)
instead.
