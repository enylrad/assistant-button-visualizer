# What we know of the game

What the game answered, and how good the proof is, so that nothing is tried twice. **Look here before asking the owner
to try something.** The other addons of the owner have a file like this one.

| Proof | It means |
| --- | --- |
| `Solid` | Seen in the game several times, or in two ways that agree |
| `Once` | Seen in the game one time |
| `Read` | It is in the source of the client, and nobody has seen it work |
| `Told` | A guide or another source says it |
| `Guess` | We suppose it, and it is still to be tuned |

"Source" is the `live` branch of [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/live), read on
2026-12-31, when it had Retail 12.1.7.71586. No names of players, characters or accounts.

## The suggestion

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| `C_AssistedCombat.GetNextCastSpell(checkForVisibleButton)` returns the number of the spell, or `nil`. Nothing in its documentation marks it as secret | `Read` | `AssistedCombatDocumentation.lua`. The client compares it with the last one in `AssistedCombatManager.lua` | That it is never secret for an addon in combat |
| No event tells that the suggestion changed. The client asks again every `assistedCombatIconUpdateRate` seconds, from 0 to 1 | `Read` | `AssistedCombatManager.lua` | |
| The suggestion is read and drawn in combat | `Once` | 2026-12-31, Retail 12.1.7.71586, with 2.0.3 | Level and class were not noted, nor whether the value was secret |
| `C_AssistedCombat.IsAvailable()` returns whether there are suggestions, and a text with the reason if not | `Read` | `AssistedCombatDocumentation.lua` | What the text says, in which language, how long it is, and when it is empty |

The game calls its assistant (`ASSISTED_COMBAT_ROTATION`) and its Edit Mode (`HUD_EDIT_MODE_MENU`) so. `Read` in its
texts, in [wago.tools](https://wago.tools/db2/GlobalStrings) on 2026-12-31:

| Client | The assistant | Edit Mode |
| --- | --- | --- |
| esES | Ayudante de botón único | Modo edición |
| frFR | Assistant à bouton unique | Mode Édition |
| deDE | Einzeltasten-Assistent | Bearbeitungsmodus |
| ptBR | Assistente de Rotação | Modo de edição |
| itIT | Assistente Monotasto | Modalità modifica |

## The spells

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| `C_Spell.GetSpellTexture`, `IsSpellUsable` and `IsSpellInRange` take a secret spell from an addon | `Read` | `SpellDocumentation.lua`: `AllowedWhenTainted` | |
| `C_Spell.GetSpellCooldown` answers secret values while the cooldowns are restricted. `GetSpellCooldownDuration` gives an object with the duration instead, and can leave out the global cooldown | `Read` | `SpellDocumentation.lua` | |
| `Cooldown:SetCooldownFromDurationObject` draws that object. Its documentation marks it as a protected function, as it does `SetPoint` and `SetSize`, which only matters on a protected frame | `Read` | `FrameAPICooldownDocumentation.lua` and `SimpleScriptRegionResizingAPIDocumentation.lua` | That it draws in combat on a frame of an addon |
| `SPELL_UPDATE_COOLDOWN` tells that a cooldown changed, the global one included | `Read` | `SpellBookDocumentation.lua` | That it comes with each spell that is cast |
| The sweep of a cooldown takes the shape of a texture (`SetSwipeTexture`), and stays still with `Pause` | `Once` | `FrameAPICooldownDocumentation.lua`, and 2027-01-01 in Retail 12.1.7.71586, in pictures of 2.1.0: with the image of the soft circle of the addon, the sweep is round and fades at the edge as the icon does | The other shapes, and that it is still: a picture cannot tell |

## The character

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| `GetSpecialization` and `GetSpecializationInfo` are the ones of `C_SpecializationInfo`, kept by an addon of Blizzard for old code that a setting of the client can turn off (`loadDeprecationFallbacks`) | `Read` | `Deprecated_Specialization_Standard.lua` | The number and the name for a character without a specialization |
| `C_SpecializationInfo.GetSpecialization` and `GetSpecializationInfo` give the number and the name of the active specialization | `Once` | 2026-12-31, Retail 12.1.7.71586: the profile of each specialization followed the change | Which of the two events the addon listens to arrives first |

## The interface

| Fact | Proof | How it was tried | Not covered |
| --- | --- | --- | --- |
| `EventRegistry` tells `EditMode.Enter` and `EditMode.Exit` | `Once` | `EditModeManager.lua`, and 2026-12-31 in Retail 12.1.7.71586: the button can be moved in Edit Mode | |
| `120107` in the TOC takes away the notice of being out of date in 12.1.7 | `Once` | 2026-12-31, Retail 12.1.7.71586, with 2.0.3 | |
| A mask of an addon can be an image in the format of the game (`BLP2` with DXT5), with its smaller sizes inside. It cuts the icon as the `TGA` did, small and large | `Once` | 2026-12-31, Retail 12.1.7.71586: the three shapes in the options | |
| `Settings.OpenToCategory` is blocked for an addon in combat (`ADDON_ACTION_BLOCKED`, on `OpenSettingsPanel`) | `Once` | `SettingsUtilDocumentation.lua` marks it as restricted, and 2026-12-31 in Retail 12.1.7.71586 it was blocked from the window of the options | That the player was in combat then was not noted. Out of combat it opens |
| The page of an addon in the options can be a frame of its own (`RegisterCanvasLayoutCategory`), with a list of the game under it (`RegisterVerticalLayoutSubcategory`). The game gives the frame its place each time it is shown, 665 by 602, and no title | `Once` | `Blizzard_SettingsPanel.lua` and `.xml`, and 2027-01-01 in Retail 12.1.7.71586: the page is well drawn, with the list that it had before 2.1.0 and without it | The measures, which are only read |
| A page of `Settings` can have buttons (`CreateSettingsButtonInitializer`), and a row can be dimmed (`AddModifyPredicate`) and looked at again when another setting changes: with `SetParentInitializer`, which indents it, or with `AddEvaluateStateCVar`, which takes the name of any setting | `Once` | `Blizzard_SettingControls.lua`, and 2026-12-31 in Retail 12.1.7.71586: the page of the options, with the second way | `SetParentInitializer` |
| A row or a header of a page of `Settings` can be left out while it has nothing to say (`AddShownPredicate`). It is asked each time the page is drawn, and not while it is open | `Read` | `Blizzard_Settings.lua` and `Blizzard_SettingsList.lua` | |
| The button of the game for the defaults leaves alone a setting that was registered without one | `Once` | `SettingMixin:SetValueToDefault` in `Blizzard_Setting.lua`, and 2026-12-31 in Retail 12.1.7.71586: the profile and the language stayed | |
| The name of a row stays as it was given. Only a header can change it (`customNameUpdateFunc`), and it is read again with `SETTINGS_HEADER_TEXT_UPDATE`. An addon can call the `OnEvent` of the header, and it changes at once | `Once` | `Blizzard_SettingControls.lua`, and 2026-12-31 in Retail 12.1.7.71586: the name of the active profile | |
| An addon can make a window with the templates of the game: the frame (`DefaultPanelBaseTemplate`), the tabs at its side (`LargeSideTabButtonTemplate`) and the slider (`MinimalSliderWithSteppersTemplate`) | `Once` | `Blizzard_SharedXML`, and 2026-12-31 in Retail 12.1.7.71586: the window of the options | |
| The art of the game has names that an addon can ask for: `SetAtlas` for the slots of the action bars (`UI-HUD-ActionBar-IconFrame`) and the lines of the options (`Options_HorizontalDivider`), and templates for the silver button (`UIMenuButtonStretchTemplate`) and the sunken panel (`InsetFrameTemplate`) | `Once` | `ActionButtonTemplate.xml`, `Blizzard_SettingsList.xml` and `SharedUIPanelTemplates.xml`, and 2027-01-01 in Retail 12.1.7.71586, in pictures of 2.1.0: the slots look sharp at 54 | Much larger or smaller sizes |
| The icons that the tabs and the choices of the window have exist in the game, by the names of `UI/Panel.lua` | `Once` | The list of icons of Wowhead, and 2027-01-01 in Retail 12.1.7.71586, in pictures of 2.1.0: every one of them is seen | That a name that does not exist gives a green square |
| An addon can have a list of choices of the game (`WowStyle1DropdownTemplate` with `SetupMenu` and `CreateRadio`). It is made anew each time it is opened, `OverrideText` gives it a text of its own, and with `resizeToText` it is as wide as that text | `Once` | `DropdownButton.lua` and `MenuTemplates.lua` in `Blizzard_Menu`, and 2027-01-01 in Retail 12.1.7.71586, in pictures of 2.1.0: it fits beside the red buttons, with its text whole | The list once it is open, and the longest texts, which are the German ones |
| A list of the game (`WowScrollBoxList` with `CreateScrollBoxListLinearView`) makes plain frames once it is told their height, and uses them again while it scrolls | `Read` | `ScrollBoxListView.lua` and `ScrollBoxLinearView.lua` | |
| Touching a frame of the game in Edit Mode calls `EditModeManagerFrame:SelectSystem`, which an addon can hear with `hooksecurefunc`. No event tells it | `Read` | `EditModeManager.lua` | That hearing it leaves Edit Mode working in combat and after it |
