---
paths:
  - "**/*.lua"
  - "*.toc"
---

# Lua for the game

- **Lua 5.1, as the client runs it.** No `goto`, integer division or bit operators, and no `require`, `os`, `io` or
  `debug`. `time()` and `date()` are globals of the game.
- **One namespace.** Every file starts with `local _, ns = ...` and hangs what it shares from `ns`. A module is made
  with `ns:NewModule` and starts in `OnInitialize` and `OnLogin`. No new global: the ones that exist are listed in
  `.luacheckrc`, and a frame only gets a global name when the game needs one.
- **A new file goes into `AssistantButtonVisualizer.toc` in the same commit**, after what it needs. `Core/Core.lua`
  loads first and `AssistantButtonVisualizer.lua` last.
- **One game.** The addon is for Retail only: what it uses is there, so nothing asks first whether an API exists.
  Blizzard's own `Blizzard_Deprecated*` addons do not count as being there.
- **Say how sure you are of an API.** The source is the `live` branch of
  [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/live). What it returns, whether it can be secret and
  whether it is protected is read there. What only the game can answer is asked before anything is built on it, and
  noted in [docs/KNOWLEDGE.md](../../docs/KNOWLEDGE.md).
- **A value of combat can be secret**: it can be handed to a widget, and comparing it, testing it or using it as a key
  raises an error. Ask `Client.IsSecret` first.
- **The game is read only in `Core/Client.lua`**: the settings of the client, the character, its target and the spells.
  The rest of the files only use the widgets, events and timers of the game.
- **`Core/` holds the logic and `UI/` shows it.** `Core/` creates no visible frame and does not call `UI/`: it sends a
  message of `ns.MESSAGES` with `ns:SendMessage`, and `UI/` listens. A new message goes into that list.
- **What is saved outlives the version.** `AssistantButtonVisualizerDB` is read by every later version: a change of its
  shape is a new entry of `Database.MIGRATIONS`, and one that was published is never edited.
- **An option is said once, in `Core/Options.lua`**: its default, its limits and its choices. A new one goes there with
  a text for each choice, and the saved data takes it without a migration.
- **Hot paths make no garbage.** The suggestion is read about ten times per second: nothing there creates a table or a
  closure.
- **Numbers have a name**, at the top of the file, with a comment when the name cannot say why.
- **The game is the proof, and only the owner can give it.** Never say a change works in the game.

## What the addon never does

- It never casts, targets or presses anything for the player.
- It never changes the action bars. The only exception takes away, once, the spell that 1.x had left in a slot.
- It never changes a secure frame in combat (`InCombatLockdown`), nor replaces a function of the game.
- It never saves the name of another player.
