# Workflow

What holds in any repository of the owner is in [git.md](../.claude/rules/general/git.md); this is what is particular
here.

## The cycle of a change

1. **Decide.** Something a player will see differently is shown to the owner before it is coded, as a prototype.
   Something that depends on what the game answers waits until the game was asked.
2. **Build**, on a branch from `develop`: the logic in `Core/`, then what is saved, then what `UI/` shows.
3. **Self-check.** `npm run check`, and the whole diff read again as if somebody else had written it.
4. **Try it in the game.** Only the owner can: say what to try. What it teaches goes in [KNOWLEDGE.md](KNOWLEDGE.md).
5. **Open the pull request**, with the documents updated in it, once no other is open. **The owner approves and merges,
   always.**

## Checks

| Moment | What is checked |
| --- | --- |
| Claude runs a command | It does not skip the hooks, rewrite pushed history, push to the main branches, approve or merge |
| `git commit` | The branch, the message, and that the staged Lua is formatted and passes the linter |
| `git push` | The branch, that nothing is left uncommitted, and `npm run check` |
| Pull request (`.github/workflows/ci.yml`) | The title and the messages, `npm run check` on a clean machine, and that the addon packages |
| `v*` tag (`.github/workflows/release.yml`) | All of it again, and that the tag is in `main` and is the version. Then it publishes |

`npm run check` runs the linter (luacheck), the formatter (StyLua), the TOC, the texts, that the version of the TOC is
the one of the changelog, the tests of the tools and the ones of the addon (`npm run test:core`). `npm run format`
formats the code. `./tools/setup.ps1` prepares a clone once.

The rules of `.github/rulesets/`, applied in GitHub, let nothing be merged into `develop` or `main` without the checks
of the pull request. A change in those files changes nothing by itself: it has to be applied there too. The
`AssistantButtonVisualizer` artifact of a run is the addon as it would be published.

## Trying it in the game

`./tools/link-wow.ps1 -WowRoot "<World of Warcraft folder>"` links the clone into Retail. The game then loads **the
branch that is checked out**: do not switch branches while trying one.

- `/reload` loads a change. A new file in the TOC needs the game to be restarted.
- `/console scriptErrors 1` shows the errors of Lua.
- The suggestions need a specialization that has them, and most of what is seen changes in combat: a training dummy is
  enough.
- The game writes the saved variables on `/reload` and on logout, and not before.

## Documents

| Document | When it changes |
| --- | --- |
| `CLAUDE.md` and `.claude/rules` | A rule was missing, or is not needed any more |
| `README.md` | What the addon does, or how to work on it, changes |
| `docs/CURSEFORGE.md` | What the addon does changes. The owner pastes it into CurseForge |
| `CHANGELOG.md` | In the pull request of each release |
| `docs/RELEASING.md` | How a version is published changes |
| `docs/KNOWLEDGE.md` | The game answered something |
| `docs/ROADMAP.md` | Something is finished, or left for later |

`.claude/rules/general/` names nothing of this repository, so it can be copied as it is to any other of the owner.
