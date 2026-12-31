# Instructions for AI agents

The rules are in [CLAUDE.md](CLAUDE.md), about this project, and in `.claude/rules/general/`, about any:
[working.md](.claude/rules/general/working.md), [code.md](.claude/rules/general/code.md) and
[git.md](.claude/rules/general/git.md). Read them before changing anything, then what your task needs:
[lua.md](.claude/rules/lua.md) before writing Lua, [tests.md](.claude/rules/tests.md) before writing a test, and
[texts.md](.claude/rules/texts.md) before writing or translating a text or the release notes. With any assistant, these
hold:

- Never skip the git hooks, push to `develop` or `main`, or approve or merge a pull request: the owner does.
- No co-author or AI attribution lines in commits or pull requests.
- No data of a real person anywhere in the repository, its issues or its screenshots. The name of a character counts.
- Never create or push a `v*` tag, which marks a published version, without the owner saying so.
- Never say a change works in the game: nothing here can run it. Say what the owner should try.
