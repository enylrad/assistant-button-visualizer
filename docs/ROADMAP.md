# Roadmap

What is still to be done, and only that. A pull request that finishes something here takes it out, and what the owner
wants for later is added. What is done is told in the [changelog](../CHANGELOG.md).

Whatever changes how something looks or moves needs a prototype that the owner approves before it is coded.

## 2.1.0

- **A new name, This One!**, in the game, the README and CurseForge, where the owner renames the project. The folder,
  the TOC and `AssistantButtonVisualizerDB` keep the old one: the game saves the settings under it, and players would
  lose them.
- **A new command, `/thisone`**. `/abv` keeps working, for the macros and the habit of who has it.
- **A window of its own for the options**, with `/thisone`: the icon drawn at one side, showing each change at once,
  and the shapes, the borders and the styles chosen from pictures. The page of the game stays, because it has a search.
- **A small window beside the button** to change its look while it is placed, in Edit Mode and with `/thisone move`.
- **Ready-made styles**, the **cooldown** on the icon, and **why there is no suggestion**.
- **French, German, Portuguese and Italian.** Somebody who speaks them has to review them.
- **A better page on CurseForge**, at the end, when there is something to show: pictures of the icon in a fight and of
  the options, as OMW has.

## To be asked to the game

- What `C_AssistedCombat.IsAvailable()` says when there are no suggestions.
- Whether the cooldown can be drawn in combat with `SetCooldownFromDurationObject`.
