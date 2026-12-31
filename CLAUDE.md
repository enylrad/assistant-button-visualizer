# This One!

An addon for World of Warcraft Retail. It shows the spell that the assisted combat of the game suggests, as an icon that
the player puts anywhere on the screen. It only shows: it never casts, and places nothing on the action bars.

It was called Assistant Button Visualizer until 2.1.0. The repository, the folder, the TOC, the global names and
`AssistantButtonVisualizerDB` keep that name: the game saves the settings under it, and players would lose them.

This file is about this addon. The rules that hold in any repository of the owner (working together, code, git) are in
`.claude/rules/general/`. Claude Code loads both; with another assistant, read them.

## Where things are

Read what the task needs, not everything.

| To | Read |
| --- | --- |
| Write Lua, or know what the addon never does | [.claude/rules/lua.md](.claude/rules/lua.md) |
| Write a test | [.claude/rules/tests.md](.claude/rules/tests.md) |
| Write or translate a text or the release notes | [.claude/rules/texts.md](.claude/rules/texts.md) |
| Know what loads, and in which order | [AssistantButtonVisualizer.toc](AssistantButtonVisualizer.toc) |
| Follow the process, run the checks, try a change in the game | [docs/WORKFLOW.md](docs/WORKFLOW.md) |
| Publish a version | [docs/RELEASING.md](docs/RELEASING.md) |
| Know what the game answered already, before asking the owner to try it | [docs/KNOWLEDGE.md](docs/KNOWLEDGE.md) |
| Know what is still to be done, or note something for later | [docs/ROADMAP.md](docs/ROADMAP.md) |

## What is particular here

- Branches start from `develop`: `feature/<name>`, `fix/<topic>`, `docs/<topic>`, `build/<topic>`, `test/<topic>` or
  `release/<version>`. `main` holds released versions only. Pull requests into `develop` are squashed.
- The repository is public: the CI runs on every pull request.
- **It is already published**, and players have their settings saved since 1.x. No change loses them.
- **The game runs nowhere but in the game.** After `npm run check` the owner tries the change, and the game loads the
  checked-out branch through the link of `tools/link-wow.ps1`. Say what to try. Never say a change was verified in the
  game.
- **There are no previews.** Where the general rules ask for one, the owner looks at the screen in the game.
  Screenshots are welcome when the interface changes, with made-up names.
- **Nothing of another addon enters the repository**, neither code nor data, unless its license allows it here (LGPL-3)
  and is kept beside it.
- The product speaks English, Spanish (the one of Spain), French, German, Portuguese (the one of Brazil) and Italian.
