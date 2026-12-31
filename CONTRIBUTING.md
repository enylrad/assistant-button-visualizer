# Contributing

You can write in English or in Spanish.

## Issues

If something doesn't work or you have an idea,
[open an issue](https://github.com/enylrad/assistant-button-visualizer/issues/new/choose) with one of the two forms.
Anybody who sees this repository sees its issues: **never post data of a real person**, yours included. The name of a
character or a friend counts, so hide it in the screenshots.

## Pull requests

A small one that does one thing is read and answered soonest.

1. **Branch from `develop`**: `fix/<topic>` or `feature/<name>`. `main` only holds released versions.
2. **Set up the clone** once. It needs [Node.js](https://nodejs.org), the version in `.nvmrc`. On Windows, in
   PowerShell:
   ```powershell
   ./tools/setup.ps1
   ```
   It turns on the git hooks, installs the formatter and downloads the linter. On macOS or Linux: `npm ci`,
   `git config core.hooksPath .githooks`, and luacheck 1.2.0 in the `PATH`.
3. **Try it in the game.** `./tools/link-wow.ps1 -WowRoot "<your World of Warcraft folder>"` links the clone into
   Retail, and `/reload` loads a change. A new file in the TOC needs the game to be restarted. Turn the errors on with
   `/console scriptErrors 1`.
4. **Run the checks**: `npm run check`. `npm run format` formats the code. The hooks run the formatter and the linter on
   each commit, and every check on each push.
5. **Open the pull request into `develop`** and fill in its template: what it changes, what you tried in the game, and
   what you did not check.

What makes one easy to accept:

- **One topic**, and about 400 lines at most. Formatting and renames go apart from logic.
- **It only shows.** The addon never casts for the player nor changes the action bars.
- **The settings that players have saved still load.**
- **Every new text is in English and in Spanish**, in `Locales/`. If you do not write Spanish, say so and it will be
  added.
- **Nothing copied from another addon**, neither code nor data, unless its license allows it here.

Commits follow [Conventional Commits](https://www.conventionalcommits.org) (`fix: keep the position after a change of
profile`). The owner reviews and merges every pull request, and publishes the versions.

The rest of the conventions are in [CLAUDE.md](CLAUDE.md) and `.claude/rules/`, written for AI assistants and just as
true for people, and the process is in [docs/WORKFLOW.md](docs/WORKFLOW.md).
