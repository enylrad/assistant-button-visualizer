---
paths:
  - "tests/**"
  - "Core/**"
---

# Writing tests

**A test is useful if it fails when the behavior breaks.** Coverage only says that the code ran.

Nothing here can run the game. A test loads the Lua of the addon outside it, with the API of the game replaced by
made-up answers.

`npm run test:core` runs every `tests/*_test.lua` in Lua 5.1, each test in a new one. A file starts with
`local suite = ...` and gets from it `test`, `equal`, `load` (the addon, before any event), `login` (with the saved
variables given), `relog` (with the ones there are) and `game`, which is `tests/game.lua`: the client and its events.
When `Core/` starts using another API of the game, its answer is added there as the client gives it, read in the
`live` branch of `Gethe/wow-ui-source` or seen in the game.

| What | How it is checked |
| --- | --- |
| Logic in `Core/` | A test, through the interface of its module |
| What is saved | A test that loads data as an earlier version saved it |
| How the game answers, and how `UI/` looks | In the game, by the owner |
| Texts and the TOC | `npm run check` |

- Test what a player or another module would notice, not how it is done inside: rewriting the code without changing what
  it does breaks no test.
- Write the expected value by hand. Calculating it with the same code proves nothing.
- Include what is awkward: nothing yet, a value the game gives as nil or as a secret, combat, damaged data.
- Replace only what is outside: the API of the game and the clock.
- The characters of a test have made-up names.
- A fixed fault in `Core/` starts with the test that shows it.
