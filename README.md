# This One!

An addon for **World of Warcraft Retail** (Midnight) that shows, anywhere on the screen, the spell that the Assistant
Button of the game (Single-Button Assistant) suggests.

The game shows its suggestion on the action bar, far from where the player looks. The addon asks the assisted combat
system of the game which spell comes next, and shows its icon next to the character, under the target or wherever the
player puts it.

It was called Assistant Button Visualizer until 2.1.0. The repository, the folder of the addon and its saved settings
keep that name, so nobody loses theirs.

## Install

With the CurseForge app, or by hand: download the zip of the newest file from
[CurseForge](https://www.curseforge.com/wow/addons/assistant-button-visualizer) and unpack it in
`_retail_\Interface\AddOns`. The icon starts in the center of the screen.

## What it does and does not do

- It only shows. It never casts, and places nothing on the action bars.
- The icon is moved from the Edit Mode of the game, with `/thisone move` or from the options, with a small window beside
  it to change its look there. The rest of the time the clicks go through it.
- It is seen always, in combat, with a hostile target or in instances. It hides when there is no suggestion, and also
  while mounted if the player wants. When the game has no suggestions for the character, the options say why.
- It is red when the target is out of range, blue without enough power and gray when the spell cannot be used, and it
  flashes when the suggestion changes. It can also show the cooldown of the spell, as the action bars do.
- Its look can be chosen: three ready-made styles, four shapes, the size, the border, and the opacity in
  and out of combat.
- The settings are shared by every character, or are of each character or of each specialization, and a profile can be
  copied from another one or deleted.
- It speaks English, Spanish, French, German, Portuguese and Italian: the one of the game, or another one chosen in its
  options.
- Versions 1.x kept the spell of the Assistant Button in an action slot (88 by default). It is taken out of that slot
  once, on the first login, and the settings stay.

The options are in Options > AddOns, and in a window that the addons menu of the minimap opens. Both show the button
large, as it is seen in each situation: at rest, in combat, mounted... Beside it, in tabs, are its look, its signals,
when it is seen and the profiles, with a picture of each choice, and what was changed can be undone. Under the page of
the addon there is a list of all the options, with the search of the game and the language. There are commands too:

| Command | What it does |
| --- | --- |
| `/thisone` | Opens that window, also in combat |
| `/thisone options` | Opens the options of the game on the page of the addon |
| `/thisone move` | Moves the icon; right-click it or press Escape to finish |
| `/thisone reset` | Brings it back to the center of the screen |
| `/thisone help` | Lists the commands |

`/abv`, the command of the versions before, does the same.

## Development

How to take part is in [CONTRIBUTING.md](CONTRIBUTING.md).

Once after cloning, install the tools and turn on the git hooks (needs Node.js, the version in `.nvmrc`):

```powershell
./tools/setup.ps1
```

Then every check runs with one command, and `npm run format` formats the code:

```powershell
npm run check
```

It runs the linter (luacheck), the formatter (StyLua), the checks of the texts, the TOC and the version, the tests of
the tools, and the tests of the addon, in Lua 5.1 and against a made-up game (`npm run test:core`). The hooks in
`.githooks` run the formatter and the linter on each commit, and every check on each push. The CI runs them again on
every pull request, and keeps the packaged addon.

To load the working copy in the game, link it into the AddOns folder of Retail, and `/reload` after each change. A new
file needs the game started again, and `/console scriptErrors 1` shows the errors:

```powershell
./tools/link-wow.ps1                                   # the default WoW folder
./tools/link-wow.ps1 -WowRoot "D:\World of Warcraft"   # another one
./tools/link-wow.ps1 -Remove                           # remove the link
```

### Structure

`AssistantButtonVisualizer.toc` lists every file in the order the game loads it.

```
Core/     namespace, modules, events of the game, what is read from the game, localization, the list of options, saved
          variables with the profiles, and the suggestion
Locales/  enUS (base), esES (also used for esMX), frFR, deDE, ptBR and itIT
Media/    the icon of the addon, the floor behind the button in the window, and the masks that give shape to the icon of
          the spell, written by npm run art
UI/       how the icon is drawn, the button, how it is moved, the page of the options, and the windows
tests/    the tests of the addon, and the made-up game they run against
tools/    linking into the game, setup, the images, and the checks of npm run check
tooling/  the guards behind the git hooks
docs/     how a change is made (WORKFLOW.md) and a version published (RELEASING.md), what the game answered and how good
          the proof is (KNOWLEDGE.md), what is still to be done (ROADMAP.md), and the description of the addon on
          CurseForge (CURSEFORGE.md)
```

## License

GNU Lesser General Public License v3.0 (LGPL-3.0). See [LICENSE](LICENSE) for the LGPL terms and [COPYING](COPYING) for
the GNU GPL v3 they build on.

The icon of the addon was made for it with Gemini, an image generator. It copies no art of the game.

The floor behind the button in the window of the options (`Floor`) is a picture of the game. It belongs to Blizzard
Entertainment, and is not under the license of the addon. The frames and the rest of the icons of the windows are of the
game too, but they are not here: the addon asks the game for them by their name.
