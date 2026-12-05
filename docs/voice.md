# The site's voice

How the pages this repository writes are worded: the home page
(`data/home.toml`), Concepts, Try it and the section intros. Kevin set
these rules on 2026-12-05 (#7). Documentation pages come from each
library's own repository and follow that repository's style.

## Voice

- Write like a founder or senior engineer explaining the product to a
  peer over coffee.
- Lead with the concrete problem, then how the software mechanically
  solves it.
- Keep sentences short. Mix crisp five-word statements with plain,
  natural explanation.
- Use active verbs and plain English: "cuts build times in half", not
  "optimizes deployment velocity".

## Never

- These words: seamless, empower, elevate, streamline, supercharge,
  unlock, next-generation, cutting-edge, game-changer, robust,
  scalable, holistic, ecosystem, paradigm, leverage, delve.
- Filler openers: "In today's fast-paced world", "Whether you're a
  startup or an enterprise", "Say goodbye to".
- A symmetrical three-part list in every feature block.
- A claim with no proof. Where a claim needs a number or a concrete
  example, write a bracketed placeholder, such as
  `[Lookup time with and without an index, on N vertices.]`, for Kevin
  to fill in. Never invent one. A strict build is not a release while
  a placeholder is still on a page.

## The kind of sentence wanted

Explain what the thing is, all the way down. For example: "The graph
is stored that way on disk too. The engine manages its own
memory-mapped files; there is no other database underneath."
