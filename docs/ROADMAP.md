# Roadmap

What is still to be done, and only that. A pull request that finishes something here takes it out, and what the owner
wants for later is added. What is done is told in the [changelog](../CHANGELOG.md).

Whatever changes how something looks or moves needs a prototype that the owner approves before it is coded.

## 2.0.3

- **The number of the current game** in the TOC, which is behind, so the game shows the addon as out of date.

## Structure

- **Retail only**: the code for Classic and Forever goes out, and what is read from the game stays in one file.
- **One list of settings**, with the default, the limits and the choices of each one. Today they are in three places.
- **Smaller masks**, in the format of the game, if it takes them.

## 2.1.0

- **A new name, This One!**, in the game, the README and CurseForge, where the owner renames the project. The folder,
  the TOC and `AssistantButtonVisualizerDB` keep the old one: the game saves the settings under it, and players would
  lose them.
- **A new command, `/thisone`**. `/abv` keeps working, for the macros and the habit of who has it.
- **The options in a page of the game**, with its search and its defaults, in place of the one drawn by hand.
- **A window beside the button** to change its look while seeing it, in Edit Mode and with `/thisone move`.
- **Ready-made styles**, the **cooldown** on the icon, and **why there is no suggestion**.
- **Safer profiles**: copying and resetting ask first, and the ones that are not used can be deleted.
- **French, German, Portuguese and Italian.** Somebody who speaks them has to review them.

## To be asked to the game

- What `C_AssistedCombat.IsAvailable()` says when there are no suggestions.
- Whether the cooldown can be drawn in combat with `SetCooldownFromDurationObject`.
- Whether a `BLP` works as a mask.
